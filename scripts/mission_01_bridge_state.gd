extends RefCounted

const SimulationManager = preload("res://scripts/simulation_manager.gd")
const TacticalMath = preload("res://scripts/tactical_math.gd")
const MissionDataScript = preload("res://scripts/resources/mission_data.gd")
const StarSystemDataScript = preload("res://scripts/resources/star_system_data.gd")

const LIGHT_SPEED_MPS: float = 299792458.0
const LIGHT_MINUTE_M: float = LIGHT_SPEED_MPS * 60.0
const PRE_MISSION_HISTORY_SECONDS: float = 480.0
const FIXED_STEP_SECONDS: float = 0.5
const ENEMY_LAUNCH_TIME_SECONDS: float = 360.0
const DESTROYER_REPORT_TIME_SECONDS: float = 480.0
const CRUISER_REPORT_TIME_SECONDS: float = 840.0
const ENEMY_IMPACT_TIME_SECONDS: float = 1560.0
const ENEMY_MISSILE_LAUNCH_TIME_SECONDS: float = 360.0
const ENEMY_MISSILE_SPEED_MPS: float = LIGHT_SPEED_MPS * 0.4
const COUNTER_MISSILE_SPEED_MPS: float = LIGHT_SPEED_MPS * 0.4
const OFFENSIVE_MISSILE_SPEED_MPS: float = LIGHT_SPEED_MPS * 0.4
const COUNTER_MISSILE_BASE_HIT_PROBABILITY: float = 0.8
const OFFENSIVE_MISSILE_BASE_HIT_PROBABILITY: float = 0.75
const MISSILE_PN_NAVIGATION_CONSTANT: float = 3.0
const MISSILE_MAX_LATERAL_ACCELERATION_MPS2: float = 400000.0
const FORWARD_WING_WINDOW_END_SECONDS: float = 1440.0
const FORWARD_WING_DEFEATED_JAMMER_REDUCTION: float = 1.0
const HYPER_LIMIT_X_LM: float = -2.5
const HYPER_BURN_ACCELERATION_MPS2: float = 40000.0
const HYPER_BURN_MAX_SPEED_MPS: float = LIGHT_SPEED_MPS * 0.08
const HYPER_WARP_TIME_MULTIPLIER: float = 60.0
const ORBIT_WARP_TIME_MULTIPLIER: float = 180.0
const WARSPITE_BROADSIDE_RANGE_LM: float = 7.0
const WARSPITE_BROADSIDE_SALVO_SIZE: int = 4
const WARSPITE_BROADSIDE_DAMAGE: float = 28.0
const ENERGY_WEAPON_RANGE_LM: float = 1.5
const ENERGY_WEAPON_DPS: float = 0.6
const ENEMY_ENERGY_WEAPON_DPS: float = 0.45
const CALEDON_ORBIT_RADIUS_LM: float = 0.6
const CRUISER_HYPER_DISENGAGE_SECONDS: float = 180.0
const PASSIVE_SENSOR_STRENGTH: float = 8.0
const ACTIVE_SENSOR_STRENGTH: float = 16.0
const ACTIVE_UNCERTAINTY_FACTOR: float = 0.5
const COUNTER_EW_UNCERTAINTY_FACTOR: float = 1.25
const COUNTER_SENSOR_STRENGTH: float = PASSIVE_SENSOR_STRENGTH
const ENEMY_JAMMER_STRENGTH: float = 2.0
const ENEMY_DECOY_STRENGTH: float = 1.0
const EXPOSED_COUNTER_EW_JAMMER_BONUS: float = 4.0
const COUNTER_EW_LIGHT_DELAY_SECONDS: float = 120.0
const COUNTER_BACKGROUND_NOISE: float = 1.0
const BASE_PD_INTERCEPT_PROBABILITY: float = 0.25
const SCREEN_PD_BONUS_PROBABILITY: float = 0.35
const WARSPITE_MAX_HULL_HP: float = 100.0
const WARSPITE_MAX_SIDEWALL_HP: float = 100.0
const ENEMY_MISSILE_DAMAGE: float = 65.0
const MISSION_RANDOM_SEED: int = 20261213
const ORDER_RESOLUTION_SECONDS: float = 60.0
const SCREEN_MAX_ACCELERATION_MPS2: float = 5000.0
const SCREEN_MAX_SPEED_MPS: float = LIGHT_SPEED_MPS * 0.01
const SCREEN_VELOCITY_RESPONSE_SECONDS: float = 5.0
const SCREEN_POSITION_TOLERANCE_M: float = 10000.0
const SCREEN_VELOCITY_TOLERANCE_MPS: float = 25.0
const ORDER_TIME_EPSILON: float = 1.0e-9

const CONTACT_IDS: Array[String] = ["ghost", "destroyers", "cruisers"]
const CONTACT_DEFINITIONS: Dictionary = {
	"ghost": {
		"title": "ANOMALOUS GHOST",
		"range_light_minutes": 6.0,
		"report_delay_seconds": 360.0,
		"visible_at_seconds": 0.0,
		"quality": "LOW",
		"base_uncertainty_light_minutes": 0.08,
		"note": "Flickering gravity-wedge signature near the outer gas giant."
	},
	"destroyers": {
		"title": "DESTROYER WING",
		"range_light_minutes": 2.0,
		"report_delay_seconds": 120.0,
		"visible_at_seconds": DESTROYER_REPORT_TIME_SECONDS,
		"quality": "MEDIUM",
		"base_uncertainty_light_minutes": 0.06,
		"note": "Two hostile contacts revealed ahead of the task group's course."
	},
	"cruisers": {
		"title": "MISSILE CRUISERS",
		"range_light_minutes": 8.0,
		"report_delay_seconds": 480.0,
		"visible_at_seconds": CRUISER_REPORT_TIME_SECONDS,
		"quality": "LOW",
		"base_uncertainty_light_minutes": 0.1,
		"note": "Long-range launch detected. Salvo timing is provisional."
	}
}

enum AlertState {
	CRUISE,
	BATTLE_STATIONS
}

enum ScreenOrderState {
	NOT_ISSUED,
	TRANSMITTING,
	ACTIVE
}

enum EnemyMissileState {
	NOT_LAUNCHED,
	INBOUND,
	INTERCEPTED,
	IMPACTED,
	PD_INTERCEPTED,
	EVADED
}

enum CounterMissileState {
	NOT_FIRED,
	TRANSMITTING,
	IN_FLIGHT,
	INTERCEPTED,
	MISSED,
	FAILED
}

enum OffensiveMissileState {
	NOT_FIRED,
	TRANSMITTING,
	IN_FLIGHT,
	HIT,
	MISSED,
	FAILED
}

enum SensorMode {
	PASSIVE,
	ACTIVE
}

enum SensorOrderState {
	IDLE,
	TRANSMITTING
}

enum PresentedAspect {
	FORE,
	PORT,
	STARBOARD,
	AFT
}

enum AspectOrderState {
	IDLE,
	TRANSMITTING
}

enum InterceptCourse {
	NONE,
	FLANK_INTERCEPT,
	BROADSIDE_CLOSURE,
	HOLD_COURSE,
	HYPER_OUT,
	ORBIT_CALEDON,
	CUSTOM_WAYPOINT,
	TURNOVER_BRAKE
}

enum CruiserGroupState {
	ACTIVE,
	DISENGAGING,
	DESTROYED,
	SURRENDERED,
	HYPERED_OUT
}

enum EnemyCommanderPersonality {
	CAUTIOUS,
	BALANCED,
	FANATICAL
}

enum HailState {
	IDLE,
	IN_TRANSIT,
	RESPONSE_RECEIVED,
	NO_RESPONSE
}

enum BoardingState {
	NOT_AVAILABLE,
	READY,
	SHUTTLE_LAUNCHED,
	DOCKING,
	SECURING_SHIP,
	COMPLETED
}

enum InterceptOrderState {
	IDLE,
	TRANSMITTING,
	ACTIVE
}

enum MissionOutcome {
	IN_PROGRESS,
	VICTORY,
	DEFEAT,
	ESCAPED
}

enum EnemyAIState {
	APPROACH,
	AMBUSH_WAVE_1,
	WAVE_2_COMMITTED,
	FLANK_STRIKE,
	RETREATING
}

var mission_data
var star_system_data = StarSystemDataScript.create_caledon_system()
var alert_state: int = AlertState.CRUISE
var screen_order_state: int = ScreenOrderState.NOT_ISSUED
var enemy_missile_state: int = EnemyMissileState.NOT_LAUNCHED
var counter_missile_state: int = CounterMissileState.NOT_FIRED
var offensive_missile_state: int = OffensiveMissileState.NOT_FIRED
var warspite_salvo_state: int = OffensiveMissileState.NOT_FIRED
var cruiser_group_state: int = CruiserGroupState.ACTIVE
var cruiser_group_hull_hp: float = 100.0
var cruiser_group_sidewall_hp: float = 100.0
var enemy_commander_personality: int = EnemyCommanderPersonality.BALANCED
var _cruiser_disengage_hull_threshold: float = 55.0
var _cruiser_surrender_hull_threshold: float = 30.0
var _cruiser_surrender_range_lm: float = 3.5
var _cruiser_retreats_when_winchester: bool = true
var energy_weapons_firing: bool = false
var enemy_energy_weapons_firing: bool = false
var warspite_reactor_heat: float = 0.0
var reactor_overdrive_active: bool = false
var reactor_overheated_tripped: bool = false
var damage_control_active: bool = false
var sidewall_boost_remaining_seconds: float = 0.0
var sidewall_boost_cooldown_seconds: float = 0.0
# Subsystem damage & DC priority (#2)
var subsys_port_sw_hp: float = 100.0
var subsys_stbd_sw_hp: float = 100.0
var subsys_reactor_hp: float = 100.0
var subsys_fire_control_hp: float = 100.0
var dc_priority: String = "hull"
var last_damaged_subsystem: String = ""
var last_repaired_subsystem: String = ""
# Officer Stress & Composure (#3)
var crew_stress: float = 0.0
var composure_cooldown_seconds: float = 0.0
# EW Ghost / Decoy Drones (#4)
var ew_decoy_charges: int = 2
var ew_decoy_max_charges: int = 2
var ew_decoy_active_remaining: float = 0.0
var ew_decoy_cooldown_seconds: float = 0.0
# Time-on-Target (ToT) Salvo Coordination (#1)
var tot_salvo_bonus_active: bool = false
var tot_salvos_fired: int = 0
# CIC Event Log (#7)
var cic_log: Array[Dictionary] = []
# Operation Starfall (Mission 02A) tactical state
var tarsis_alarm_triggered: bool = false
var tarsis_alarm_time: float = -1.0
var tarsis_alarm_reason: String = ""
var hammerfall_undocked: bool = false
var hammerfall_spool_seconds: float = 360.0
var relief_squadron_arrived: bool = false
var relief_countdown_seconds: float = 1200.0
var anvil_station_destroyed: bool = false
var picket_spoofed_by_decoy: bool = false
var _relief_salvo_launched: bool = false
# Ghost Trail (Mission 02B) tactical state
var convoy_alpha_scanned: bool = false
var convoy_beta_scanned: bool = false
var gamma_unmasked: bool = false
var gamma_unmask_time: float = -1.0
var gamma_escape_deadline: float = -1.0
var ksdf_warning_received: bool = false
var shadow_fang_ambush_sprung: bool = false
var _gt_ambush_wave_2_launched: bool = false
var _gt_qship_salvo_launched: bool = false
var ksdf_exclusion_breach_seconds: float = 0.0
var neutral_roe_violation: bool = false
var gamma_boarded: bool = false
var caledon_orbit_achieved: bool = false
var boarding_state: int = BoardingState.NOT_AVAILABLE
var _boarding_start_time: float = -1.0
var intel_captured: bool = false
var captured_faction_name: String = ""
var captured_intel_summary: String = ""
var enemy_ai_state: int = EnemyAIState.APPROACH
var forward_wing_defeated: bool = false
var flank_salvo_launched: bool = false
var flank_salvo_prevented: bool = false
var counter_salvos_remaining: int = 2
var offensive_salvos_remaining: int = 2
var warspite_salvos_remaining: int = 3
var sensor_mode: int = SensorMode.PASSIVE
var sensor_order_state: int = SensorOrderState.IDLE
var sensor_strength: float = PASSIVE_SENSOR_STRENGTH
var enemy_jammer_strength: float = ENEMY_JAMMER_STRENGTH
var enemy_decoy_strength: float = ENEMY_DECOY_STRENGTH
var background_noise: float = COUNTER_BACKGROUND_NOISE
var task_group_exposed: bool = false
var enemy_counter_ew_active: bool = false
var presented_aspect: int = PresentedAspect.FORE
var aspect_order_state: int = AspectOrderState.IDLE
var intercept_course: int = InterceptCourse.NONE
var intercept_order_state: int = InterceptOrderState.IDLE
var flagship_throttle: float = 1.0
var flagship_heading_rad: float = 0.0
var flagship_roll_inverted: bool = false
var flagship_rolling: bool = false
var _roll_complete_time: float = -1.0
var bearing_driven_aspect: bool = false
var _custom_waypoint_m: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])
var _has_custom_waypoint: bool = false
var cruisers_intercept_engaged: bool = false
var hyper_out_contested: bool = false
var hyper_limit_reached: bool = false
var warspite_hull_hp: float = WARSPITE_MAX_HULL_HP
var warspite_port_sidewall_hp: float = WARSPITE_MAX_SIDEWALL_HP
var warspite_starboard_sidewall_hp: float = WARSPITE_MAX_SIDEWALL_HP
var mission_outcome: int = MissionOutcome.IN_PROGRESS
var last_defense_outcome: String = "NONE"
var auto_pause_on_salvo_warning: bool = true
var hail_state: int = HailState.IDLE
var hail_target_contact_id: String = ""
var hail_response_text: String = ""
var hail_unread: bool = false

var _simulation
var _enemy_missiles: Array[Dictionary] = []
var _counter_missiles: Array[Dictionary] = []
var _offensive_missiles: Array[Dictionary] = []
var _warspite_missiles: Array[Dictionary] = []
var _enemy_counter_missiles: Array[Dictionary] = []
var _enemy_cm_salvos_remaining: int = 2
var _enemy_cm_salvo_seq: int = 0
var _enemy_cm_pending_launch_time: float = -1.0
var _wave_1_launched: bool = false
var _wave_2_launched: bool = false
var _counter_salvo_seq: int = 0
var _offensive_salvo_seq: int = 0
var _warspite_salvo_seq: int = 0
var _counter_reload_ready_time: float = -1.0
var _offensive_reload_ready_time: float = -1.0
var _warspite_reload_ready_time: float = -1.0
var _warspite_salvo_launch_time: float = -1.0
var _warspite_salvo_intercept_time: float = -1.0
var _warspite_salvo_hit_probability: float = 0.0
var _warspite_intercept_position_lm: Vector2 = Vector2.ZERO
var _cruiser_disengage_start_time: float = -1.0
var _hail_reply_time_seconds: float = -1.0
var _hail_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _screen_order_delivery_time: float = -1.0
var _sensor_order_delivery_time: float = -1.0
var _pending_sensor_mode: int = SensorMode.PASSIVE
var _aspect_order_delivery_time: float = -1.0
var _pending_aspect: int = PresentedAspect.FORE
var _intercept_order_delivery_time: float = -1.0
var _intercept_activation_time: float = -1.0
var _pending_intercept_course: int = InterceptCourse.NONE
var _active_intercept_waypoints_m: Array[PackedFloat64Array] = []
var _active_intercept_waypoint_index: int = 0
var _salvo_warning_triggered: bool = false
var _flank_warning_triggered: bool = false
var _wave_2_warning_triggered: bool = false
var _pending_auto_pause_reason: String = ""
var _first_active_emission_time: float = -1.0
var _scenario_enemy_jammer_strength: float = ENEMY_JAMMER_STRENGTH
var _scenario_enemy_decoy_strength: float = ENEMY_DECOY_STRENGTH
var _counter_missile_launch_time: float = -1.0
var _counter_missile_intercept_time: float = -1.0
var _counter_missile_hit_probability: float = 0.0
var _counter_intercept_position_lm: Vector2 = Vector2.ZERO
var _counter_target_wave: String = ""
var _offensive_missile_launch_time: float = -1.0
var _offensive_missile_intercept_time: float = -1.0
var _offensive_missile_hit_probability: float = 0.0
var _offensive_intercept_position_lm: Vector2 = Vector2.ZERO
var _last_counter_guidance_accel_mps2: float = 0.0
var _last_offensive_guidance_accel_mps2: float = 0.0
var _mission_rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(
	mission_seed: int = MISSION_RANDOM_SEED,
	custom_mission_data = null
) -> void:
	if custom_mission_data != null:
		mission_data = custom_mission_data
		_mission_rng.seed = mission_seed if mission_seed != MISSION_RANDOM_SEED else mission_data.random_seed
	else:
		mission_data = MissionDataScript.create_mission_01_default(mission_seed)
		_mission_rng.seed = mission_seed

	_scenario_enemy_jammer_strength = mission_data.base_enemy_jammer_strength
	_scenario_enemy_decoy_strength = mission_data.base_enemy_decoy_strength
	background_noise = mission_data.background_noise
	warspite_hull_hp = mission_data.flagship_data.max_hull_hp
	warspite_port_sidewall_hp = mission_data.flagship_data.max_sidewall_hp
	warspite_starboard_sidewall_hp = mission_data.flagship_data.max_sidewall_hp
	counter_salvos_remaining = mission_data.counter_salvo_charges
	offensive_salvos_remaining = mission_data.offensive_salvo_charges
	warspite_salvos_remaining = mission_data.warspite_salvo_charges
	_init_enemy_commander_personality(mission_seed)
	_hail_rng.seed = mission_seed ^ 0x7C31
	if is_operation_starfall():
		star_system_data = StarSystemDataScript.create_tarsis_reach_system()
		ew_decoy_charges = 3
		ew_decoy_max_charges = 3
		cruiser_group_hull_hp = 120.0
		cruiser_group_sidewall_hp = 0.0
		_enemy_cm_salvos_remaining = 2
	elif is_ghost_trail():
		star_system_data = StarSystemDataScript.create_new_geneva_system()
		ew_decoy_charges = 3
		ew_decoy_max_charges = 3
		cruiser_group_hull_hp = 100.0
		cruiser_group_sidewall_hp = 75.0
		_enemy_cm_salvos_remaining = 3

	_recalculate_ew_state()
	_simulation = SimulationManager.new(
		-mission_data.pre_mission_history_seconds,
		mission_data.fixed_step_seconds,
		600.0
	)
	_register_scenario_entities()
	_simulation.advance_frame(mission_data.pre_mission_history_seconds, 1.0)


func is_operation_starfall() -> bool:
	return mission_data != null and mission_data.mission_id == "mission_02a"


func is_ghost_trail() -> bool:
	return mission_data != null and mission_data.mission_id == "mission_02b"


func get_gamma_escape_remaining_seconds() -> float:
	if not is_ghost_trail() or not gamma_unmasked or gamma_escape_deadline < 0.0:
		return 0.0
	if cruiser_group_state == CruiserGroupState.SURRENDERED or cruiser_group_state == CruiserGroupState.DESTROYED:
		return 0.0
	return maxf(0.0, gamma_escape_deadline - _simulation.sim_time_seconds)


func can_scan_transponder(contact_id: String) -> bool:
	if not is_ghost_trail() or mission_outcome != MissionOutcome.IN_PROGRESS:
		return false
	if contact_id == "convoy_alpha":
		return not convoy_alpha_scanned and get_target_live_range_lm(contact_id) <= 4.0
	if contact_id == "convoy_beta":
		return not convoy_beta_scanned and get_target_live_range_lm(contact_id) <= 4.0
	if contact_id == "cruisers":
		return not gamma_unmasked and get_target_live_range_lm(contact_id) <= 4.0
	return false


func scan_transponder(contact_id: String) -> String:
	if not can_scan_transponder(contact_id):
		return ""
	var now: float = _simulation.sim_time_seconds
	if contact_id == "convoy_alpha":
		convoy_alpha_scanned = true
		var msg_a: String = "RANS SPECTRE SCAN: Convoy Alpha transponder authentic (Talos Bulk Ore Haulers). HOLD FIRE."
		add_cic_log("EW", msg_a, "INFO")
		return msg_a
	if contact_id == "convoy_beta":
		convoy_beta_scanned = true
		var msg_b: String = "RANS SPECTRE SCAN: Convoy Beta verified neutral (Kagura KSDF Freighter & KCV-07). Maintain 2.0 lm exclusion zone."
		add_cic_log("EW", msg_b, "INFO")
		return msg_b
	if contact_id == "cruisers":
		gamma_unmasked = true
		gamma_unmask_time = now
		gamma_escape_deadline = now + 600.0
		# Blockade runner blows open concealed weapon bays, fires a surprise 4-missile Q-Ship salvo, and burns hard for Oakhaven!
		_simulation.set_entity_acceleration("cruisers", _vector(6500.0, 400.0))
		if not _gt_qship_salvo_launched:
			_gt_qship_salvo_launched = true
			var q_state: Dictionary = _simulation.get_entity_state("cruisers")
			var qx_lm: float = q_state["position"][0] / LIGHT_MINUTE_M
			var qy_lm: float = q_state["position"][1] / LIGHT_MINUTE_M
			_launch_enemy_wave("QSHIP", 4, qx_lm, now + 20.0, now + 260.0, qy_lm)
		_pending_auto_pause_reason = "BLOCKADE RUNNER UNMASKED — Q-SHIP LAUNCHING SURPRISE SALVO & BURNING FOR OAKHAVEN!"
		var msg_g: String = "BLOCKADE RUNNER UNMASKED! Q-Ship container bays blown open — 4-missile surprise salvo inbound & burning for Oakhaven (10:00)!"
		add_cic_log("EW", msg_g, "ALERT")
		return msg_g
	return ""


func _update_ghost_trail_events() -> void:
	if not is_ghost_trail() or mission_outcome != MissionOutcome.IN_PROGRESS:
		return
	var now: float = _simulation.sim_time_seconds

	# Live KSDF 2.0 lm exclusion zone check around neutral Convoy Beta (KCV-07)
	var beta_range: float = get_target_live_range_lm("convoy_beta")
	if beta_range < 2.0:
		if not ksdf_warning_received:
			ksdf_warning_received = true
			_pending_auto_pause_reason = "KSDF KCV-07 WARNING — INSIDE 2.0 LM EXCLUSION ZONE!"
			add_cic_log("COMMS", "KSDF CORVETTE KCV-07: Republic warship, you have breached our 2.0 lm sovereign exclusion zone — alter course immediately!", "ALERT")
		ksdf_exclusion_breach_seconds += FIXED_STEP_SECONDS
		if not neutral_roe_violation and ksdf_exclusion_breach_seconds >= 45.0:
			neutral_roe_violation = true
			add_cic_log("COMMS", "DIPLOMATIC PROTEST FILED BY KSDF KCV-07 — Sovereign exclusion zone violated (-1 RANS Political Will)!", "ALERT")
	elif not ksdf_warning_received and now >= 300.0 - ORDER_TIME_EPSILON:
		ksdf_warning_received = true
		add_cic_log("COMMS", "KSDF CORVETTE KCV-07: Republic warship, maintain a 2.0 lm exclusion zone around sovereign Kagura cargo.", "INFO")

	# 90 seconds after Convoy Gamma is unmasked — VHN Shadow Fang ambush springs from Hades-2 moon shadow!
	if (
		gamma_unmasked
		and not shadow_fang_ambush_sprung
		and now >= gamma_unmask_time + 90.0 - ORDER_TIME_EPSILON
	):
		shadow_fang_ambush_sprung = true
		mission_data.destroyer_report_time_seconds = now
		_pending_auto_pause_reason = "AMBUSH SPRUNG — VHN SHADOW FANG & 2× RAIDER DESTROYERS IGNITING DRIVES!"
		add_cic_log("EW", "AMBUSH SPRUNG! VHN Shadow Fang & 2× Raider Destroyers emerging from Hades-2 moon shadow!", "ALERT")
		if not _wave_1_launched:
			_wave_1_launched = true
			_launch_enemy_wave(
				"AMBUSH",
				mission_data.enemy_missile_data.salvo_size,
				6.6,
				now + 40.0,
				now + 360.0,
				-1.9
			)
			enemy_ai_state = EnemyAIState.AMBUSH_WAVE_1

	# Wave 2 from VHN Shadow Fang (+4 min after Wave 1) if ambush wing is still alive
	if (
		shadow_fang_ambush_sprung
		and not _gt_ambush_wave_2_launched
		and not forward_wing_defeated
		and now >= gamma_unmask_time + 330.0 - ORDER_TIME_EPSILON
	):
		_gt_ambush_wave_2_launched = true
		_launch_enemy_wave(
			"AMBUSH_2",
			mission_data.enemy_missile_data.salvo_size,
			6.6,
			now + 40.0,
			now + 360.0,
			-1.9
		)
		add_cic_log("EW", "VHN SHADOW FANG LAUNCHING SECOND AMBUSH SALVO!", "ALERT")

	# Destroyer Flank Salvo (+5 min after unmasking) if player has not neutralized the ambush wing
	if (
		shadow_fang_ambush_sprung
		and not flank_salvo_launched
		and not forward_wing_defeated
		and now >= gamma_unmask_time + 390.0 - ORDER_TIME_EPSILON
	):
		flank_salvo_launched = true
		_launch_enemy_wave("FLANK", 2, 6.2, now + 35.0, now + 300.0, -1.7)
		add_cic_log("EW", "VHN AMBUSH DESTROYERS LAUNCHING FLANK SALVO!", "ALERT")

	# If Q-Ship was destroyed while Shadow Fang ambush was active, victory completes once ambush wing is defeated
	if (
		cruiser_group_state == CruiserGroupState.DESTROYED
		and (not shadow_fang_ambush_sprung or forward_wing_defeated)
	):
		mission_outcome = MissionOutcome.VICTORY
		last_defense_outcome = "GAMMA_DESTROYED_PARTIAL_INTEL"

	# Cut Q-Ship escape thrust once crippled or destroyed
	if cruiser_group_state == CruiserGroupState.SURRENDERED or cruiser_group_state == CruiserGroupState.DESTROYED:
		_simulation.set_entity_acceleration("cruisers", _vector(0.0, 0.0))

	# Oakhaven hyper-limit escape deadline if Convoy Gamma is still active
	if (
		gamma_unmasked
		and gamma_escape_deadline > 0.0
		and cruiser_group_state == CruiserGroupState.ACTIVE
		and now >= gamma_escape_deadline - ORDER_TIME_EPSILON
	):
		cruiser_group_state = CruiserGroupState.HYPERED_OUT
		mission_outcome = MissionOutcome.ESCAPED
		last_defense_outcome = "GAMMA_ESCAPED_OAKHAVEN"
		add_cic_log("TACTICAL", "CONVOY GAMMA TRANSLATED TO OAKHAVEN — NAV-CORE LOST!", "ALERT")


func get_mission_id() -> String:
	return mission_data.mission_id if mission_data != null else "mission_01"


func get_hammerfall_spool_remaining_seconds() -> float:
	if not is_operation_starfall() or not tarsis_alarm_triggered or hammerfall_undocked or anvil_station_destroyed:
		return 0.0
	return maxf(0.0, (tarsis_alarm_time + hammerfall_spool_seconds) - _simulation.sim_time_seconds)


func get_relief_squadron_eta_seconds() -> float:
	if not is_operation_starfall() or not tarsis_alarm_triggered or relief_squadron_arrived:
		return 0.0
	return maxf(0.0, (tarsis_alarm_time + relief_countdown_seconds) - _simulation.sim_time_seconds)


func trigger_tarsis_alarm(reason: String) -> void:
	if not is_operation_starfall() or tarsis_alarm_triggered:
		return
	tarsis_alarm_triggered = true
	tarsis_alarm_time = _simulation.sim_time_seconds
	tarsis_alarm_reason = reason
	_pending_auto_pause_reason = "TARSIS ALARM: %s — VHN Hammerfall cold-start initiated!" % reason
	add_cic_log("EW", "TARSIS ALARM TRIPPED (%s) — Hammerfall spool-up 06:00; Relief Squadron ETA 20:00!" % reason, "ALERT")


func _update_starfall_events() -> void:
	if not is_operation_starfall() or mission_outcome != MissionOutcome.IN_PROGRESS:
		return
	var now: float = _simulation.sim_time_seconds

	# Mark Anvil Station destroyed if orbital depot hull hits 0
	if not anvil_station_destroyed and (cruiser_group_state == CruiserGroupState.DESTROYED or cruiser_group_hull_hp <= 0.0):
		anvil_station_destroyed = true
		cruiser_group_state = CruiserGroupState.DESTROYED
		add_cic_log("TACTICAL", "DEPOT 09 (ANVIL STATION) DESTROYED — Plot HYPER OUT course to extract!", "SUCCESS")

	# Track whether RANS Spectre's Ghost Decoy Drone spoofed the VHN Picket Destroyers
	if not tarsis_alarm_triggered and ew_decoy_active_remaining > 0.0 and not picket_spoofed_by_decoy:
		picket_spoofed_by_decoy = true
		add_cic_log("EW", "RANS SPECTRE Ghost Decoy Drone drawing VHN Picket Destroyers off-axis — stealth window extended!", "INFO")

	# EMCON alarm triggers: Active Radar, opening fire, or Picket Sweep detection
	if not tarsis_alarm_triggered:
		if sensor_mode == SensorMode.ACTIVE:
			trigger_tarsis_alarm("ACTIVE RADAR EMISSION")
		elif (
			warspite_salvo_state == OffensiveMissileState.IN_FLIGHT
			or offensive_missile_state == OffensiveMissileState.IN_FLIGHT
		):
			trigger_tarsis_alarm("WEAPONS LAUNCH DETECTED")
		else:
			# Without Spectre's Ghost Decoy Drone, VHN Picket Destroyers spot TG 14.2 at T+18:00.
			# With Spectre's decoy active/deployed, pickets chase the false track off-axis and
			# TG 14.2 stays undetected until it opens fire or goes Active Radar!
			if (
				not picket_spoofed_by_decoy
				and not forward_wing_defeated
				and now >= 1080.0 - ORDER_TIME_EPSILON
			):
				trigger_tarsis_alarm("VHN PICKET SWEEP CONTACT")

	# Hammerfall cold-start completion (undocks and interposes sidewalls over Anvil Station)
	if (
		tarsis_alarm_triggered
		and not hammerfall_undocked
		and not anvil_station_destroyed
		and now >= tarsis_alarm_time + hammerfall_spool_seconds - ORDER_TIME_EPSILON
	):
		hammerfall_undocked = true
		cruiser_group_sidewall_hp = 85.0
		add_cic_log("TACTICAL", "VHN HAMMERFALL UNDOCKED — Heavy cruiser interposing sidewalls over Anvil Station!", "ALERT")
		if not _wave_1_launched:
			_launch_enemy_wave(
				"WAVE_1",
				mission_data.enemy_missile_data.salvo_size,
				8.0,
				now + 60.0,
				now + 420.0
			)
			_wave_1_launched = true
			enemy_ai_state = EnemyAIState.AMBUSH_WAVE_1

	# Relief Squadron arrival at Hyper-Limit (20 minutes after alarm)
	if (
		tarsis_alarm_triggered
		and not relief_squadron_arrived
		and now >= tarsis_alarm_time + relief_countdown_seconds - ORDER_TIME_EPSILON
	):
		relief_squadron_arrived = true
		_pending_auto_pause_reason = "VHN RELIEF SQUADRON TRANSLATED AT HYPER-LIMIT — EXTRACT IMMEDIATELY!"
		add_cic_log("EW", "VHN RELIEF SQUADRON (2x BC) TRANSLATED AT HYPER-LIMIT — EXTRACT IMMEDIATELY!", "ALERT")
		if not _relief_salvo_launched:
			_relief_salvo_launched = true
			_launch_enemy_wave(
				"RELIEF",
				6,
				6.0,
				now + 30.0,
				now + 420.0
			)
			enemy_ai_state = EnemyAIState.WAVE_2_COMMITTED

	# Unspoofed VHN Picket Destroyers fire a single relative-timed flank salvo 60s after alarm
	if (
		tarsis_alarm_triggered
		and not flank_salvo_launched
		and not flank_salvo_prevented
		and not forward_wing_defeated
		and not picket_spoofed_by_decoy
		and now >= tarsis_alarm_time + 60.0 - ORDER_TIME_EPSILON
	):
		_launch_enemy_wave(
			"FLANK",
			mission_data.flank_salvo_size,
			2.0,
			now + 45.0,
			now + 360.0
		)
		flank_salvo_launched = true
		enemy_ai_state = EnemyAIState.FLANK_STRIKE


func advance_frame(real_delta_seconds: float, time_multiplier: float) -> void:
	_simulation.advance_frame(
		real_delta_seconds,
		time_multiplier,
		Callable(self, "_before_simulation_step")
	)
	_update_ew_events()
	_update_aspect_events()
	_update_intercept_events()
	_update_hail_events()
	_update_salvo_warning()
	_update_missile_events()
	_update_starfall_events()
	_update_ghost_trail_events()
	if (
		screen_order_state == ScreenOrderState.TRANSMITTING
		and _simulation.sim_time_seconds
		>= _screen_order_delivery_time - ORDER_TIME_EPSILON
	):
		screen_order_state = ScreenOrderState.ACTIVE


func get_sim_time_seconds() -> float:
	return _simulation.sim_time_seconds


func toggle_alert_state() -> int:
	alert_state = (
		AlertState.BATTLE_STATIONS
		if alert_state == AlertState.CRUISE
		else AlertState.CRUISE
	)
	return alert_state


func is_battle_stations() -> bool:
	return alert_state == AlertState.BATTLE_STATIONS


func get_screen_order_status() -> String:
	match screen_order_state:
		ScreenOrderState.TRANSMITTING:
			return "TRANSMITTING"
		ScreenOrderState.ACTIVE:
			return "ACTIVE"
	return "NOT_ISSUED"


func get_available_contact_ids() -> Array[String]:
	if is_ghost_trail():
		var gt_ids: Array[String] = ["convoy_alpha", "convoy_beta", "cruisers"]
		if shadow_fang_ambush_sprung:
			gt_ids.append("destroyers")
		return gt_ids
	var result: Array[String] = []
	for contact_id in CONTACT_IDS:
		if is_operation_starfall() and contact_id == "ghost":
			continue
		var def: Dictionary = get_contact_definition(contact_id)
		if _simulation.sim_time_seconds >= float(def.get("visible_at_seconds", 0.0)):
			result.append(contact_id)
	return result


func get_contact_definition(contact_id: String) -> Dictionary:
	if contact_id == "inbound_salvo" or contact_id.begins_with("inbound_salvo:"):
		var w_tag: String = contact_id.substr(14) if contact_id.begins_with("inbound_salvo:") else ""
		var title_s: String = (
			"INBOUND SALVO [%s]" % w_tag
			if not w_tag.is_empty()
			else "INBOUND HOSTILE SALVO"
		)
		return {
			"title": title_s,
			"quality": "HIGH",
			"note": "Incoming anti-ship missiles — use Counter-Missiles (RANS Spitfire) to intercept."
		}
	if contact_id == "convoy_alpha":
		return {
			"title": "CONVOY ALPHA [VERIFIED CIVILIAN]" if convoy_alpha_scanned else "CONVOY ALPHA (TALOS HAULERS)",
			"range_light_minutes": 3.8,
			"report_delay_seconds": 60.0,
			"visible_at_seconds": 0.0,
			"quality": "HIGH" if convoy_alpha_scanned else "MEDIUM",
			"base_uncertainty_light_minutes": 0.04,
			"note": (
				"Verified legitimate Talos Bulk Ore Haulers. ROE: HOLD FIRE."
				if convoy_alpha_scanned
				else "Merchant ore haulers on the Eastern Trade Lane. Scan transponder in EW within 5.5 lm to verify."
			)
		}
	if contact_id == "convoy_beta":
		return {
			"title": "CONVOY BETA [VERIFIED NEUTRAL KSDF]" if convoy_beta_scanned else "CONVOY BETA (KSDF + CORVETTE)",
			"range_light_minutes": 4.0,
			"report_delay_seconds": 60.0,
			"visible_at_seconds": 0.0,
			"quality": "HIGH" if convoy_beta_scanned else "MEDIUM",
			"base_uncertainty_light_minutes": 0.04,
			"note": (
				"Verified neutral Kagura (KSDF) sovereign freighter + Escort Corvette KCV-07. Maintain 2.0 lm exclusion zone."
				if convoy_beta_scanned
				else "Armed neutral convoy broadcasting Kagura (KSDF) sovereign IDs. Scan in EW to verify; do not provoke!"
			)
		}
	assert(CONTACT_DEFINITIONS.has(contact_id), "Unknown contact ID: " + contact_id)
	var def: Dictionary = CONTACT_DEFINITIONS[contact_id].duplicate()
	if is_ghost_trail():
		match contact_id:
			"cruisers":
				def["title"] = (
					"VHN Q-SHIP 'STARLIGHT' [HOSTILE]"
					if gamma_unmasked
					else "CONVOY GAMMA ('STARLIGHT MERCHANT')"
				)
				def["range_light_minutes"] = 4.4
				def["visible_at_seconds"] = 0.0
				def["quality"] = "HIGH" if gamma_unmasked else "LOW"
				def["note"] = (
					"UNMASKED VAELOR BLOCKADE RUNNER! Disable drives (<=45% hull) and board with RANS Talon-1 before Oakhaven escape!"
					if gamma_unmasked
					else "Bulk freighter with anomalous grav-drive signature broadcasting a Talos ID. Scan transponder in EW within 5.5 lm!"
				)
			"destroyers":
				def["title"] = "VHN SHADOW FANG AMBUSH WING"
				def["range_light_minutes"] = 5.8
				def["visible_at_seconds"] = 0.0
				def["quality"] = "MEDIUM"
				def["note"] = "VHN Shadow Fang & 2× Raider Destroyers emerging from Hades-2 moon shadow to cover Convoy Gamma's escape!"
	elif is_operation_starfall():
		match contact_id:
			"ghost":
				def["title"] = "DEPOT 09 (ANVIL STATION)"
				def["range_light_minutes"] = 8.0
				def["note"] = "Clandestine Vaelor orbital munitions drydock above Tarsis IV."
			"destroyers":
				def["title"] = "VHN PICKET DESTROYERS"
				def["visible_at_seconds"] = 120.0
				def["note"] = "Optional threat patrolling Tarsis IV. Stay PASSIVE and deploy RANS Spectre's Ghost Decoy Drone in EW to slip past undetected."
			"cruisers":
				def["title"] = "DEPOT 09 (ANVIL STATION)"
				def["range_light_minutes"] = 7.8
				def["visible_at_seconds"] = 0.0
				def["note"] = "Primary Target — Unshielded orbital drydock & docked VHN Hammerfall (cold reactors). Deploy Spectre's Ghost Decoy in EW to fool pickets, sneak inside <=7.0 lm, strike with ToT Pod Salvos, then HYPER OUT!"
	return def


func get_contact_report(contact_id: String) -> Dictionary:
	if contact_id == "inbound_salvo" or contact_id.begins_with("inbound_salvo:"):
		return {"available": false}
	var definition: Dictionary = get_contact_definition(contact_id)
	if _simulation.sim_time_seconds < definition["visible_at_seconds"]:
		return {"available": false}

	var target_id: String = _target_entity_id(contact_id)
	var flagship: Dictionary = _simulation.get_entity_state("warspite")
	var target: Dictionary = _simulation.get_entity_state(target_id)
	var delay_seconds: float = definition["report_delay_seconds"]
	var observation_time: float = _simulation.sim_time_seconds - delay_seconds
	var historical: Dictionary = _simulation.sample_entity(target_id, observation_time)
	if not historical.get("available", false):
		var error_message: String = (
			"Historical track for %s is unavailable at T+%.1f."
			% [contact_id, _simulation.sim_time_seconds]
		)
		push_error(error_message)
		return {"available": false, "error": error_message}

	var predicted_position: PackedFloat64Array = TacticalMath.extrapolate_position(
		historical["position"],
		historical["velocity"],
		historical["acceleration"],
		delay_seconds
	)
	var uncertainty_m: float = TacticalMath.uncertainty_radius(
		definition["base_uncertainty_light_minutes"] * LIGHT_MINUTE_M,
		0.001 * LIGHT_SPEED_MPS,
		20.0,
		delay_seconds
	)
	if sensor_mode == SensorMode.ACTIVE:
		uncertainty_m *= ACTIVE_UNCERTAINTY_FACTOR
	if enemy_counter_ew_active:
		uncertainty_m *= COUNTER_EW_UNCERTAINTY_FACTOR
	return {
		"available": true,
		"title": definition["title"],
		"range_light_minutes": definition["range_light_minutes"],
		"delay_seconds": delay_seconds,
		"observation_time_seconds": observation_time,
		"quality": definition["quality"],
		"track_quality": get_track_quality(),
		"note": definition["note"],
		"ghost_position_lm": _relative_light_minutes(
			historical["position"],
			flagship["position"]
		),
		"predicted_position_lm": _relative_light_minutes(
			predicted_position,
			flagship["position"]
		),
		"uncertainty_light_minutes": uncertainty_m / LIGHT_MINUTE_M,
		"current_target_position": target["position"]
	}


func get_tactical_picture() -> Dictionary:
	var flagship: Dictionary = _simulation.get_entity_state("warspite")
	var friendly_positions: Array[Vector2] = []
	for entity_id in ["warspite", "spitfire", "gallant"]:
		var state: Dictionary = _simulation.get_entity_state(entity_id)
		friendly_positions.append(
			_relative_light_minutes(state["position"], flagship["position"])
		)

	var tracks: Dictionary = {}
	for contact_id in get_available_contact_ids():
		var report: Dictionary = get_contact_report(contact_id)
		if report.get("available", false):
			tracks[contact_id] = report

	var missile_tracks: Array[Dictionary] = []
	for enemy_msl in _enemy_missiles:
		if (
			enemy_msl["state"] == EnemyMissileState.INBOUND
			and _simulation.sim_time_seconds >= enemy_msl["report_time"] - ORDER_TIME_EPSILON
		):
			var incoming: Dictionary = _simulation.get_entity_state(enemy_msl["id"])
			missile_tracks.append({
				"id": enemy_msl["id"],
				"kind": "INBOUND",
				"wave": enemy_msl["wave"],
				"position_lm": _relative_light_minutes(
					incoming["position"],
					flagship["position"]
				),
				"origin_lm": (
					_relative_light_minutes(enemy_msl["origin_m"], flagship["position"])
					if enemy_msl.has("origin_m")
					else enemy_msl["origin_lm"]
				),
				"target_lm": (
					_relative_light_minutes(enemy_msl["target_m"], flagship["position"])
					if enemy_msl.has("target_m")
					else enemy_msl["target_lm"]
				),
				"eta_seconds": maxf(0.0, enemy_msl["impact_time"] - _simulation.sim_time_seconds),
				"hit_probability": -1.0
			})
	for counter_msl in _counter_missiles:
		if counter_msl["state"] == CounterMissileState.IN_FLIGHT:
			var counter: Dictionary = _simulation.get_entity_state(counter_msl["id"])
			missile_tracks.append({
				"id": counter_msl["id"],
				"kind": "COUNTER",
				"position_lm": _relative_light_minutes(
					counter["position"],
					flagship["position"]
				),
				"origin_lm": (
					_relative_light_minutes(counter_msl["origin_m"], flagship["position"])
					if counter_msl.has("origin_m")
					else counter_msl["origin_lm"]
				),
				"target_lm": (
					_relative_light_minutes(counter_msl["target_m"], flagship["position"])
					if counter_msl.has("target_m")
					else counter_msl["intercept_position_lm"]
				),
				"eta_seconds": maxf(0.0, counter_msl["intercept_time"] - _simulation.sim_time_seconds),
				"hit_probability": _counter_missile_hit_probability
			})
	for offensive_msl in _offensive_missiles:
		if offensive_msl["state"] == OffensiveMissileState.IN_FLIGHT:
			var offensive: Dictionary = _simulation.get_entity_state(offensive_msl["id"])
			missile_tracks.append({
				"id": offensive_msl["id"],
				"kind": "OFFENSIVE",
				"position_lm": _relative_light_minutes(
					offensive["position"],
					flagship["position"]
				),
				"origin_lm": (
					_relative_light_minutes(offensive_msl["origin_m"], flagship["position"])
					if offensive_msl.has("origin_m")
					else offensive_msl["origin_lm"]
				),
				"target_lm": (
					_relative_light_minutes(offensive_msl["target_m"], flagship["position"])
					if offensive_msl.has("target_m")
					else offensive_msl["intercept_position_lm"]
				),
				"eta_seconds": maxf(0.0, offensive_msl["intercept_time"] - _simulation.sim_time_seconds),
				"hit_probability": _offensive_missile_hit_probability
			})
	for warspite_msl in _warspite_missiles:
		if warspite_msl["state"] == OffensiveMissileState.IN_FLIGHT:
			var wmsl: Dictionary = _simulation.get_entity_state(warspite_msl["id"])
			missile_tracks.append({
				"id": warspite_msl["id"],
				"kind": "BROADSIDE",
				"position_lm": _relative_light_minutes(
					wmsl["position"],
					flagship["position"]
				),
				"origin_lm": (
					_relative_light_minutes(warspite_msl["origin_m"], flagship["position"])
					if warspite_msl.has("origin_m")
					else warspite_msl["origin_lm"]
				),
				"target_lm": (
					_relative_light_minutes(warspite_msl["target_m"], flagship["position"])
					if warspite_msl.has("target_m")
					else warspite_msl["intercept_position_lm"]
				),
				"eta_seconds": maxf(0.0, warspite_msl["intercept_time"] - _simulation.sim_time_seconds),
				"hit_probability": _warspite_salvo_hit_probability
			})
	for ecm in _enemy_counter_missiles:
		if ecm["state"] == CounterMissileState.IN_FLIGHT:
			var ecm_ent: Dictionary = _simulation.get_entity_state(ecm["id"])
			var dyn_origin_lm: Vector2 = _relative_light_minutes(
				ecm.get("launch_pos_m", ecm_ent["position"]),
				flagship["position"]
			)
			var dyn_target_lm: Vector2 = _relative_light_minutes(
				ecm.get("meet_pos_m", ecm_ent["position"]),
				flagship["position"]
			)
			for wmsl_ref in _warspite_missiles:
				if wmsl_ref["id"] == ecm["target_id"] and wmsl_ref["state"] == OffensiveMissileState.IN_FLIGHT:
					var t_ent: Dictionary = _simulation.get_entity_state(wmsl_ref["id"])
					dyn_target_lm = _relative_light_minutes(t_ent["position"], flagship["position"])
					break
			missile_tracks.append({
				"id": ecm["id"],
				"kind": "ENEMY_CM",
				"position_lm": _relative_light_minutes(
					ecm_ent["position"],
					flagship["position"]
				),
				"origin_lm": dyn_origin_lm,
				"target_lm": dyn_target_lm,
				"eta_seconds": maxf(0.0, ecm["intercept_time"] - _simulation.sim_time_seconds),
				"hit_probability": ecm["hit_probability"]
			})

	var flagship_pos_lm: Vector2 = Vector2(
		flagship["position"][0] / LIGHT_MINUTE_M,
		flagship["position"][1] / LIGHT_MINUTE_M
	)
	var flagship_vel_c: Vector2 = Vector2(
		flagship["velocity"][0] / LIGHT_SPEED_MPS,
		flagship["velocity"][1] / LIGHT_SPEED_MPS
	)
	var flagship_accel_vec: Vector2 = Vector2(
		flagship["acceleration"][0],
		flagship["acceleration"][1]
	)
	var flagship_accel_mps2: float = _vector_length(flagship["acceleration"])
	var cruisers_state: Dictionary = _simulation.get_entity_state("cruisers")
	var cruiser_rel_lm: Vector2 = _relative_light_minutes(
		cruisers_state["position"],
		flagship["position"]
	)
	var cruiser_live_range_lm: float = cruiser_rel_lm.length()
	var rel_vel: PackedFloat64Array = _vector(
		cruisers_state["velocity"][0] - flagship["velocity"][0],
		cruisers_state["velocity"][1] - flagship["velocity"][1]
	)
	var to_cruisers: PackedFloat64Array = _vector(
		cruisers_state["position"][0] - flagship["position"][0],
		cruisers_state["position"][1] - flagship["position"][1]
	)
	var to_cruisers_len: float = _vector_length(to_cruisers)
	var cruiser_closing_c: float = 0.0
	if to_cruisers_len > 1.0:
		cruiser_closing_c = -(
			to_cruisers[0] * rel_vel[0] + to_cruisers[1] * rel_vel[1]
		) / (to_cruisers_len * LIGHT_SPEED_MPS)

	var star_rel_lm: Vector2 = star_system_data.star_world_origin_lm - flagship_pos_lm
	var system_bodies: Array[Dictionary] = []
	for b in star_system_data.bodies:
		var world_b: Vector2 = star_system_data.get_body_world_lm(b)
		var entry: Dictionary = b.duplicate(true)
		entry["position_lm"] = world_b - flagship_pos_lm
		system_bodies.append(entry)
	var star_system_pic: Dictionary = {
		"system_name": star_system_data.system_name,
		"faction_tag": star_system_data.faction_tag,
		"star_name": star_system_data.star_name,
		"spectral_class": star_system_data.spectral_class,
		"star_mass_solar": star_system_data.star_mass_solar,
		"star_color": star_system_data.star_color,
		"star_position_lm": star_rel_lm,
		"hyper_limit_lm": star_system_data.hyper_limit_lm,
		"hyper_limit_au": star_system_data.hyper_limit_au,
		"flagship_star_dist_lm": (flagship_pos_lm - star_system_data.star_world_origin_lm).length(),
		"bodies": system_bodies,
		"hyper_junctions": star_system_data.hyper_junctions
	}

	var picture: Dictionary = {
		"friendly_positions": friendly_positions,
		"missile_range_lm": WARSPITE_BROADSIDE_RANGE_LM,
		"tracks": tracks,
		"star_system": star_system_pic,
		"planet_position_lm": Vector2(10.0, 0.0) - flagship_pos_lm,
		"flagship_origin_offset_lm": -flagship_pos_lm,
		"flagship_velocity_c": flagship_vel_c,
		"flagship_speed_c": flagship_vel_c.length(),
		"flagship_accel_vec": flagship_accel_vec,
		"flagship_accel_mps2": flagship_accel_mps2,
		"cruiser_live_range_lm": cruiser_live_range_lm,
		"cruiser_closing_c": cruiser_closing_c,
		"alert_state": "BATTLE STATIONS" if is_battle_stations() else "CRUISE CONDITION",
		"screen_order_status": get_screen_order_status(),
		"screen_formation_established": is_escort_screen_formation_established(),
		"presented_aspect": get_presented_aspect_name(),
		"hull_hp": warspite_hull_hp,
		"port_sidewall_hp": warspite_port_sidewall_hp,
		"starboard_sidewall_hp": warspite_starboard_sidewall_hp,
		"pd_probability": get_point_defense_probability(),
		"sensor_mode": get_sensor_mode_name(),
		"forward_wing_defeated": forward_wing_defeated,
		"cruiser_group_state": get_cruiser_group_state_name(),
		"cruiser_group_hull_hp": cruiser_group_hull_hp,
		"cruiser_group_sidewall_hp": cruiser_group_sidewall_hp,
		"cruisers_neutralized": are_cruisers_neutralized(),
		"energy_weapons_firing": energy_weapons_firing,
		"enemy_energy_weapons_firing": enemy_energy_weapons_firing,
		"caledon_orbit_achieved": caledon_orbit_achieved,
		"mission_id": get_mission_id(),
		"is_operation_starfall": is_operation_starfall(),
		"is_ghost_trail": is_ghost_trail(),
		"convoy_alpha_scanned": convoy_alpha_scanned,
		"convoy_beta_scanned": convoy_beta_scanned,
		"gamma_unmasked": gamma_unmasked,
		"gamma_escape_remaining": get_gamma_escape_remaining_seconds(),
		"shadow_fang_ambush_sprung": shadow_fang_ambush_sprung,
		"gamma_boarded": gamma_boarded,
		"neutral_roe_violation": neutral_roe_violation,
		"tarsis_alarm_triggered": tarsis_alarm_triggered,
		"tarsis_alarm_reason": tarsis_alarm_reason,
		"hammerfall_undocked": hammerfall_undocked,
		"hammerfall_spool_remaining": get_hammerfall_spool_remaining_seconds(),
		"relief_eta_remaining": get_relief_squadron_eta_seconds(),
		"relief_squadron_arrived": relief_squadron_arrived,
		"anvil_station_destroyed": anvil_station_destroyed,
		"picket_spoofed_by_decoy": picket_spoofed_by_decoy,
		"boarding_state": get_boarding_status_name(),
		"intel_captured": intel_captured,
		"captured_faction_name": captured_faction_name,
		"flagship_heading_rad": flagship_heading_rad,
		"flagship_throttle": flagship_throttle,
		"flagship_rolling": flagship_rolling,
		"flagship_roll_inverted": flagship_roll_inverted,
		"bearing_driven_aspect": bearing_driven_aspect,
		"broadside_bearing_clear": is_broadside_bearing_on_cruisers(),
		"relative_bearing_deg": get_relative_bearing_to_cruisers_deg(),
		"enemy_probable_courses": {
			"cruisers": get_enemy_probable_courses("cruisers"),
			"destroyers": get_enemy_probable_courses("destroyers")
		},
		"has_custom_waypoint": _has_custom_waypoint and intercept_course == InterceptCourse.CUSTOM_WAYPOINT,
		"custom_waypoint_rel_lm": (
			_relative_light_minutes(_custom_waypoint_m, flagship["position"])
			if _has_custom_waypoint
			else Vector2.ZERO
		),
		"active_custom_trajectory_lm": (
			preview_custom_trajectory_lm(
				_relative_light_minutes(_custom_waypoint_m, flagship["position"]),
				flagship_throttle
			)["waypoints_lm"]
			if (_has_custom_waypoint and intercept_course == InterceptCourse.CUSTOM_WAYPOINT)
			else []
		),
		"caledon_orbit_active": intercept_order_state == InterceptOrderState.ACTIVE and intercept_course == InterceptCourse.ORBIT_CALEDON,
		"caledon_orbit_eta_seconds": get_caledon_orbit_eta_seconds(),
		"intercept_course": get_intercept_course_name(),
		"intercept_order_status": get_intercept_order_status(),
		"intercept_options": get_intercept_options(),
		"hyper_limit_x_lm": HYPER_LIMIT_X_LM - flagship_pos_lm.x,
		"hyper_out_active": intercept_order_state == InterceptOrderState.ACTIVE and intercept_course == InterceptCourse.HYPER_OUT,
		"hyper_out_contested": hyper_out_contested,
		"hyper_eta_seconds": get_hyper_limit_eta_seconds(),
		"salvo_summary": get_salvo_summary(),
		"missile_tracks": missile_tracks
	}
	if get_salvo_summary()["enemy_cm_intercepted"] > 0:
		picture["intercept_position_lm"] = _counter_intercept_position_lm
	if offensive_missile_state == OffensiveMissileState.HIT:
		picture["offensive_intercept_position_lm"] = _offensive_intercept_position_lm
	return picture


func get_salvo_summary() -> Dictionary:
	var enemy_inbound: int = 0
	var enemy_cm_intercepted: int = 0
	var enemy_pd_intercepted: int = 0
	var enemy_impacted: int = 0
	for enemy_msl in _enemy_missiles:
		match enemy_msl["state"]:
			EnemyMissileState.INBOUND:
				enemy_inbound += 1
			EnemyMissileState.INTERCEPTED:
				enemy_cm_intercepted += 1
			EnemyMissileState.PD_INTERCEPTED:
				enemy_pd_intercepted += 1
			EnemyMissileState.IMPACTED:
				enemy_impacted += 1

	var counter_in_flight: int = 0
	var counter_hits: int = 0
	var counter_misses: int = 0
	for counter_msl in _counter_missiles:
		match counter_msl["state"]:
			CounterMissileState.IN_FLIGHT:
				counter_in_flight += 1
			CounterMissileState.INTERCEPTED:
				counter_hits += 1
			CounterMissileState.MISSED:
				counter_misses += 1

	var offensive_in_flight: int = 0
	var offensive_hits: int = 0
	var offensive_misses: int = 0
	for offensive_msl in _offensive_missiles:
		match offensive_msl["state"]:
			OffensiveMissileState.IN_FLIGHT:
				offensive_in_flight += 1
			OffensiveMissileState.HIT:
				offensive_hits += 1
			OffensiveMissileState.MISSED:
				offensive_misses += 1

	var broadside_in_flight: int = 0
	var broadside_hits: int = 0
	var broadside_misses: int = 0
	for b_msl in _warspite_missiles:
		match b_msl["state"]:
			OffensiveMissileState.IN_FLIGHT:
				broadside_in_flight += 1
			OffensiveMissileState.HIT:
				broadside_hits += 1
			OffensiveMissileState.MISSED:
				broadside_misses += 1

	var enemy_cm_in_flight: int = 0
	var enemy_cm_hits: int = 0
	for ecm in _enemy_counter_missiles:
		if ecm["state"] == CounterMissileState.IN_FLIGHT:
			enemy_cm_in_flight += 1
		elif ecm["state"] == CounterMissileState.INTERCEPTED:
			enemy_cm_hits += 1

	return {
		"enemy_total": _enemy_missiles.size(),
		"enemy_inbound": enemy_inbound,
		"enemy_cm_intercepted": enemy_cm_intercepted,
		"enemy_pd_intercepted": enemy_pd_intercepted,
		"enemy_impacted": enemy_impacted,
		"counter_total": _counter_missiles.size(),
		"counter_in_flight": counter_in_flight,
		"counter_hits": counter_hits,
		"counter_misses": counter_misses,
		"offensive_total": _offensive_missiles.size(),
		"offensive_in_flight": offensive_in_flight,
		"offensive_hits": offensive_hits,
		"offensive_misses": offensive_misses,
		"broadside_total": _warspite_missiles.size(),
		"broadside_in_flight": broadside_in_flight,
		"broadside_hits": broadside_hits,
		"broadside_misses": broadside_misses,
		"enemy_cm_total": _enemy_counter_missiles.size(),
		"enemy_cm_in_flight": enemy_cm_in_flight,
		"enemy_cm_hits": enemy_cm_hits,
		"enemy_cm_salvos_remaining": _enemy_cm_salvos_remaining
	}


func issue_escort_screen_order() -> bool:
	if (
		alert_state != AlertState.BATTLE_STATIONS
		or screen_order_state != ScreenOrderState.NOT_ISSUED
	):
		return false
	screen_order_state = ScreenOrderState.TRANSMITTING
	_screen_order_delivery_time = (
		_simulation.sim_time_seconds + ORDER_RESOLUTION_SECONDS
	)
	return true


func get_screen_order_remaining_seconds() -> float:
	if screen_order_state != ScreenOrderState.TRANSMITTING:
		return 0.0
	return maxf(0.0, _screen_order_delivery_time - _simulation.sim_time_seconds)


func is_escort_screen_formation_established() -> bool:
	if screen_order_state != ScreenOrderState.ACTIVE:
		return false
	var flagship: Dictionary = _simulation.get_entity_state("warspite")
	for entity_id in ["spitfire", "gallant"]:
		var escort: Dictionary = _simulation.get_entity_state(entity_id)
		var offset: PackedFloat64Array = _screen_position_offset(entity_id)
		var position_error: PackedFloat64Array = _vector(
			escort["position"][0] - flagship["position"][0] - offset[0],
			escort["position"][1] - flagship["position"][1] - offset[1]
		)
		var relative_velocity: PackedFloat64Array = _vector(
			escort["velocity"][0] - flagship["velocity"][0],
			escort["velocity"][1] - flagship["velocity"][1]
		)
		if (
			_vector_length(position_error) > SCREEN_POSITION_TOLERANCE_M
			or _vector_length(relative_velocity) > SCREEN_VELOCITY_TOLERANCE_MPS
		):
			return false
	return true


func get_reported_inbound_enemy_missiles() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for enemy_msl in _enemy_missiles:
		if (
			enemy_msl["state"] == EnemyMissileState.INBOUND
			and _simulation.sim_time_seconds >= enemy_msl["report_time"] - ORDER_TIME_EPSILON
		):
			result.append(enemy_msl)
	return result


func get_counter_reload_remaining_seconds() -> float:
	if _counter_reload_ready_time < 0.0:
		return 0.0
	return maxf(0.0, _counter_reload_ready_time - _simulation.sim_time_seconds)


func get_offensive_reload_remaining_seconds() -> float:
	if _offensive_reload_ready_time < 0.0:
		return 0.0
	return maxf(0.0, _offensive_reload_ready_time - _simulation.sim_time_seconds)


func get_magazine_summary() -> Dictionary:
	return {
		"counter_remaining": counter_salvos_remaining,
		"counter_max": mission_data.counter_salvo_charges,
		"counter_reload_remaining": get_counter_reload_remaining_seconds(),
		"offensive_remaining": offensive_salvos_remaining,
		"offensive_max": mission_data.offensive_salvo_charges,
		"offensive_reload_remaining": get_offensive_reload_remaining_seconds(),
		"warspite_remaining": warspite_salvos_remaining,
		"warspite_max": mission_data.warspite_salvo_charges,
		"warspite_reload_remaining": get_warspite_reload_remaining_seconds()
	}


func get_enemy_ai_state_name() -> String:
	match enemy_ai_state:
		EnemyAIState.AMBUSH_WAVE_1:
			return "AMBUSH_WAVE_1"
		EnemyAIState.WAVE_2_COMMITTED:
			return "WAVE_2_COMMITTED"
		EnemyAIState.FLANK_STRIKE:
			return "FLANK_STRIKE"
		EnemyAIState.RETREATING:
			return "RETREATING"
	return "APPROACH"


func get_debriefing_summary() -> Dictionary:
	var salvo: Dictionary = get_salvo_summary()
	var mag: Dictionary = get_magazine_summary()
	return {
		"mission_title": mission_data.title,
		"mission_outcome": get_mission_outcome_name(),
		"last_defense_outcome": last_defense_outcome,
		"enemy_ai_state": get_enemy_ai_state_name(),
		"sim_time_seconds": _simulation.sim_time_seconds,
		"hull_hp": warspite_hull_hp,
		"port_sidewall_hp": warspite_port_sidewall_hp,
		"starboard_sidewall_hp": warspite_starboard_sidewall_hp,
		"forward_wing_defeated": forward_wing_defeated,
		"flank_salvo_launched": flank_salvo_launched,
		"flank_salvo_prevented": flank_salvo_prevented,
		"intercept_course": get_intercept_course_name(),
		"cruisers_intercept_engaged": cruisers_intercept_engaged,
		"cruiser_group_state": get_cruiser_group_state_name(),
		"cruiser_group_hull_hp": cruiser_group_hull_hp,
		"enemy_commander_personality": get_enemy_commander_personality_name(),
		"caledon_orbit_achieved": caledon_orbit_achieved,
		"mission_id": get_mission_id(),
		"is_operation_starfall": is_operation_starfall(),
		"is_ghost_trail": is_ghost_trail(),
		"gamma_unmasked": gamma_unmasked,
		"gamma_boarded": gamma_boarded,
		"shadow_fang_ambush_sprung": shadow_fang_ambush_sprung,
		"neutral_roe_violation": neutral_roe_violation,
		"anvil_station_destroyed": anvil_station_destroyed,
		"hammerfall_undocked": hammerfall_undocked,
		"tarsis_alarm_triggered": tarsis_alarm_triggered,
		"relief_squadron_arrived": relief_squadron_arrived,
		"warspite_salvos_used": mag["warspite_max"] - mag["warspite_remaining"],
		"warspite_salvos_max": mag["warspite_max"],
		"enemy_total": salvo["enemy_total"],
		"enemy_cm_intercepted": salvo["enemy_cm_intercepted"],
		"enemy_pd_intercepted": salvo["enemy_pd_intercepted"],
		"enemy_impacted": salvo["enemy_impacted"],
		"counter_salvos_used": mag["counter_max"] - mag["counter_remaining"],
		"counter_salvos_max": mag["counter_max"],
		"offensive_salvos_used": mag["offensive_max"] - mag["offensive_remaining"],
		"offensive_salvos_max": mag["offensive_max"]
	}


func can_fire_counter_missile() -> bool:
	var allow_multi_wave: bool = is_ghost_trail() or is_operation_starfall()
	return (
		alert_state == AlertState.BATTLE_STATIONS
		and mission_outcome == MissionOutcome.IN_PROGRESS
		and not get_reported_inbound_enemy_missiles().is_empty()
		and counter_salvos_remaining > 0
		and counter_missile_state != CounterMissileState.TRANSMITTING
		and (allow_multi_wave or counter_missile_state != CounterMissileState.IN_FLIGHT)
		and get_counter_reload_remaining_seconds() <= ORDER_TIME_EPSILON
	)


func fire_counter_missile(target_wave: String = "") -> bool:
	if not can_fire_counter_missile():
		return false
	counter_salvos_remaining -= 1
	_counter_target_wave = target_wave
	counter_missile_state = CounterMissileState.TRANSMITTING
	_counter_missile_launch_time = (
		_simulation.sim_time_seconds + mission_data.order_resolution_seconds
	)
	var cm_reload_s: float = 45.0 if (is_ghost_trail() or is_operation_starfall()) else mission_data.salvo_reload_seconds
	_counter_reload_ready_time = (
		_counter_missile_launch_time + cm_reload_s
	)
	return true


func _launch_counter_missile() -> void:
	var all_inbound: Array[Dictionary] = get_reported_inbound_enemy_missiles()
	if all_inbound.is_empty():
		counter_missile_state = CounterMissileState.FAILED
		return

	# If the player explicitly locked a specific inbound missile wave (e.g. "AMBUSH" vs "QSHIP"),
	# prioritize missiles from THAT wave so they can defend against multiple launchers independently!
	var inbound_targets: Array[Dictionary] = []
	if not _counter_target_wave.is_empty():
		for m in all_inbound:
			if str(m.get("wave", "")) == _counter_target_wave:
				inbound_targets.append(m)
	if inbound_targets.is_empty():
		inbound_targets = all_inbound
	_counter_target_wave = ""

	_counter_salvo_seq += 1
	var launcher: Dictionary = _simulation.get_entity_state("spitfire")
	var flagship: Dictionary = _simulation.get_entity_state("warspite")
	var cm_speed_mps: float = mission_data.counter_missile_data.speed_c * LIGHT_SPEED_MPS
	var salvo_count: int = maxi(1, mission_data.counter_missile_data.salvo_size)
	var spread_lm: float = mission_data.counter_missile_data.lateral_spread_lm
	var earliest_intercept_time: float = INF
	var launched_any: bool = false

	for i in range(salvo_count):
		var target_entry: Dictionary = inbound_targets[i % inbound_targets.size()]
		var target: Dictionary = _simulation.get_entity_state(target_entry["id"])
		var offset_fraction: float = (
			0.0 if salvo_count == 1
			else (float(i) / float(salvo_count - 1) - 0.5) * 2.0
		)
		var launch_position: PackedFloat64Array = _vector(
			launcher["position"][0],
			launcher["position"][1] + offset_fraction * spread_lm * LIGHT_MINUTE_M
		)
		var solution: Dictionary = TacticalMath.solve_intercept(
			target["position"],
			launch_position,
			target["velocity"],
			launcher["velocity"],
			cm_speed_mps
		)
		if not solution.get("reachable", false):
			continue
		var intercept_time: float = solution["time_seconds"]
		if intercept_time <= 0.0:
			continue
		var aim_point: PackedFloat64Array = solution["aim_point"]
		var aim_vector: PackedFloat64Array = _vector(
			aim_point[0] - launch_position[0],
			aim_point[1] - launch_position[1]
		)
		var aim_distance: float = _vector_length(aim_vector)
		if aim_distance <= 0.0:
			continue
		var launch_velocity: PackedFloat64Array = _vector(
			launcher["velocity"][0] + aim_vector[0] / aim_distance * cm_speed_mps,
			launcher["velocity"][1] + aim_vector[1] / aim_distance * cm_speed_mps
		)
		var missile_id: String = "counter_missile_s%d_%d" % [_counter_salvo_seq, i]
		_simulation.register_entity(
			missile_id,
			launch_position,
			launch_velocity,
			_vector(0.0, 0.0)
		)
		var intercept_lm: Vector2 = _relative_light_minutes(aim_point, flagship["position"])
		var abs_intercept_time: float = _simulation.sim_time_seconds + intercept_time
		_counter_missiles.append({
			"id": missile_id,
			"target_id": target_entry["id"],
			"state": CounterMissileState.IN_FLIGHT,
			"origin_lm": _relative_light_minutes(launch_position, flagship["position"]),
			"origin_m": launch_position.duplicate(),
			"intercept_position_lm": intercept_lm,
			"target_m": aim_point.duplicate(),
			"intercept_time": abs_intercept_time
		})
		if abs_intercept_time < earliest_intercept_time:
			earliest_intercept_time = abs_intercept_time
			_counter_intercept_position_lm = intercept_lm
		launched_any = true

	if not launched_any:
		push_error("No intercept solution is available for the incoming missile salvo.")
		counter_missile_state = CounterMissileState.FAILED
		return

	_counter_missile_intercept_time = earliest_intercept_time
	counter_missile_state = CounterMissileState.IN_FLIGHT


func get_counter_missile_status_text() -> String:
	var summary: Dictionary = get_salvo_summary()
	var reported_inbound: int = get_reported_inbound_enemy_missiles().size()
	var mag_tag: String = "MAG %d/%d" % [counter_salvos_remaining, mission_data.counter_salvo_charges]
	match counter_missile_state:
		CounterMissileState.TRANSMITTING:
			return "COUNTER SALVO (×%d) TRANSMITTING  ·  %s  ·  P=%.0f%%  ·  %s" % [
				mission_data.counter_missile_data.salvo_size,
				_format_duration(get_counter_missile_transmission_remaining_seconds()),
				_counter_missile_hit_probability * 100.0,
				mag_tag
			]
		CounterMissileState.IN_FLIGHT:
			return "COUNTER SALVO (%d IN FLIGHT)  ·  ETA %s  ·  P=%.0f%%  ·  %s" % [
				summary["counter_in_flight"],
				_format_duration(get_counter_missile_intercept_remaining_seconds()),
				_counter_missile_hit_probability * 100.0,
				mag_tag
			]
		CounterMissileState.FAILED:
			return "COUNTER-MISSILE SOLUTION FAILED  ·  " + mag_tag
	if mission_outcome != MissionOutcome.IN_PROGRESS:
		if enemy_missile_state == EnemyMissileState.INTERCEPTED:
			return "ALL SALVOS INTERCEPTED (%d/%d BY CM)" % [
				summary["enemy_cm_intercepted"],
				summary["enemy_total"]
			]
		if enemy_missile_state == EnemyMissileState.PD_INTERCEPTED:
			return "CM %d/%d  ·  PD STOPPED %d REMAINING" % [
				summary["enemy_cm_intercepted"],
				summary["enemy_total"],
				summary["enemy_pd_intercepted"]
			]
		return "CM %d/%d  ·  %d IMPACTED  ·  %s" % [
			summary["enemy_cm_intercepted"],
			summary["enemy_total"],
			summary["enemy_impacted"],
			_get_impact_summary_text()
		]
	if reported_inbound > 0:
		var reload_rem: float = get_counter_reload_remaining_seconds()
		if counter_salvos_remaining <= 0:
			return "CM MAGAZINES DEPLETED  ·  %d INBOUND  ·  RELY ON PD/SIDEWALLS" % reported_inbound
		if reload_rem > ORDER_TIME_EPSILON:
			return "RELOADING CM TUBES  ·  %s  ·  %d INBOUND  ·  %s" % [
				_format_duration(reload_rem),
				reported_inbound,
				mag_tag
			]
		if alert_state != AlertState.BATTLE_STATIONS:
			return "RAISE BATTLE STATIONS  ·  CM SALVO ×%d (P=%.0f%%)  ·  %s" % [
				mission_data.counter_missile_data.salvo_size,
				_counter_missile_hit_probability * 100.0,
				mag_tag
			]
		return "COUNTER SALVO READY (×%d vs %d INBOUND)  ·  P=%.0f%%  ·  %s" % [
			mission_data.counter_missile_data.salvo_size,
			reported_inbound,
			_counter_missile_hit_probability * 100.0,
			mag_tag
		]
	if summary["enemy_cm_intercepted"] > 0:
		return "WAVE CLEARED (%d INTERCEPTED)  ·  %s" % [
			summary["enemy_cm_intercepted"],
			mag_tag
		]
	return "AWAITING CONFIRMED MISSILE REPORT  ·  " + mag_tag


func get_counter_missile_intercept_remaining_seconds() -> float:
	if counter_missile_state != CounterMissileState.IN_FLIGHT:
		return 0.0
	return maxf(0.0, _counter_missile_intercept_time - _simulation.sim_time_seconds)


func get_counter_missile_transmission_remaining_seconds() -> float:
	if counter_missile_state != CounterMissileState.TRANSMITTING:
		return 0.0
	return maxf(0.0, _counter_missile_launch_time - _simulation.sim_time_seconds)


func get_counter_missile_hit_probability() -> float:
	return _counter_missile_hit_probability


func can_fire_offensive_salvo() -> bool:
	var dd_reported: bool = (
		shadow_fang_ambush_sprung
		if is_ghost_trail()
		else (_simulation.sim_time_seconds >= mission_data.destroyer_report_time_seconds - ORDER_TIME_EPSILON)
	)
	var range_ok: bool = (not is_ghost_trail()) or (get_target_live_range_lm("destroyers") <= 12.0)
	var has_ammo: bool = (
		offensive_salvos_remaining > 0
		or (is_ghost_trail() and warspite_salvos_remaining > 0)
	)
	return (
		alert_state == AlertState.BATTLE_STATIONS
		and mission_outcome == MissionOutcome.IN_PROGRESS
		and dd_reported
		and range_ok
		and not forward_wing_defeated
		and has_ammo
		and offensive_missile_state != OffensiveMissileState.TRANSMITTING
		and offensive_missile_state != OffensiveMissileState.IN_FLIGHT
		and get_offensive_reload_remaining_seconds() <= ORDER_TIME_EPSILON
	)


func fire_offensive_salvo() -> bool:
	if not can_fire_offensive_salvo():
		return false
	if offensive_salvos_remaining > 0:
		offensive_salvos_remaining -= 1
	elif is_ghost_trail() and warspite_salvos_remaining > 0:
		warspite_salvos_remaining -= 1
	offensive_missile_state = OffensiveMissileState.TRANSMITTING
	_offensive_missile_launch_time = (
		_simulation.sim_time_seconds + mission_data.order_resolution_seconds
	)
	_offensive_reload_ready_time = (
		_offensive_missile_launch_time + mission_data.salvo_reload_seconds
	)
	return true


func get_offensive_salvo_hit_probability() -> float:
	return _offensive_missile_hit_probability


func get_offensive_salvo_transmission_remaining_seconds() -> float:
	if offensive_missile_state != OffensiveMissileState.TRANSMITTING:
		return 0.0
	return maxf(0.0, _offensive_missile_launch_time - _simulation.sim_time_seconds)


func get_offensive_salvo_eta_remaining_seconds() -> float:
	if offensive_missile_state != OffensiveMissileState.IN_FLIGHT:
		return 0.0
	return maxf(0.0, _offensive_missile_intercept_time - _simulation.sim_time_seconds)


func get_last_counter_guidance_accel_mps2() -> float:
	return _last_counter_guidance_accel_mps2


func get_last_offensive_guidance_accel_mps2() -> float:
	return _last_offensive_guidance_accel_mps2


func get_offensive_salvo_status_text() -> String:
	var mag_tag: String = "MAG %d/%d" % [offensive_salvos_remaining, mission_data.offensive_salvo_charges]
	match offensive_missile_state:
		OffensiveMissileState.TRANSMITTING:
			return "STRIKE ORDER TRANSMITTING  ·  %s  ·  P=%.0f%%  ·  %s" % [
				_format_duration(get_offensive_salvo_transmission_remaining_seconds()),
				_offensive_missile_hit_probability * 100.0,
				mag_tag
			]
		OffensiveMissileState.IN_FLIGHT:
			return "DESTROYER STRIKE ETA  ·  %s  ·  P=%.0f%%  ·  %s" % [
				_format_duration(get_offensive_salvo_eta_remaining_seconds()),
				_offensive_missile_hit_probability * 100.0,
				mag_tag
			]
		OffensiveMissileState.HIT:
			return "DESTROYER WING DEFEATED  ·  FLANKING SALVO PREVENTED"
		OffensiveMissileState.FAILED:
			return "DESTROYER STRIKE SOLUTION FAILED  ·  " + mag_tag
	if forward_wing_defeated:
		return "DESTROYER WING DEFEATED  ·  ENEMY EW REDUCED"
	if _simulation.sim_time_seconds < mission_data.destroyer_report_time_seconds - ORDER_TIME_EPSILON:
		return "NO HOSTILE SURFACE TARGETS TRACKED  ·  " + mag_tag
	var reload_rem: float = get_offensive_reload_remaining_seconds()
	if offensive_salvos_remaining <= 0:
		return "STRIKE MAGAZINES DEPLETED  ·  DESTROYER WING ACTIVE"
	if reload_rem > ORDER_TIME_EPSILON:
		return "RELOADING STRIKE TUBES  ·  %s  ·  %s" % [
			_format_duration(reload_rem),
			mag_tag
		]
	if alert_state != AlertState.BATTLE_STATIONS:
		return "RAISE BATTLE STATIONS  ·  STRIKE P=%.0f%%  ·  %s" % [
			_offensive_missile_hit_probability * 100.0,
			mag_tag
		]
	return "GALLANT STRIKE READY (×%d)  ·  P=%.0f%%  ·  %s" % [
		mission_data.offensive_missile_data.salvo_size,
		_offensive_missile_hit_probability * 100.0,
		mag_tag
	]


func _launch_offensive_missile() -> void:
	var definition: Dictionary = CONTACT_DEFINITIONS["destroyers"]
	var delay_seconds: float = definition["report_delay_seconds"]
	var observation_time: float = _simulation.sim_time_seconds - delay_seconds
	var historical: Dictionary = _simulation.sample_entity("forward_wing", observation_time)
	if not historical.get("available", false):
		push_error("Delayed destroyer track unavailable for offensive launch.")
		offensive_missile_state = OffensiveMissileState.FAILED
		return

	_offensive_salvo_seq += 1

	var predicted_position: PackedFloat64Array = TacticalMath.extrapolate_position(
		historical["position"],
		historical["velocity"],
		historical["acceleration"],
		delay_seconds
	)
	var launcher: Dictionary = _simulation.get_entity_state("gallant")
	var flagship: Dictionary = _simulation.get_entity_state("warspite")
	var off_speed_mps: float = mission_data.offensive_missile_data.speed_c * LIGHT_SPEED_MPS
	var salvo_count: int = maxi(1, mission_data.offensive_missile_data.salvo_size)
	var spread_lm: float = mission_data.offensive_missile_data.lateral_spread_lm
	var earliest_intercept_time: float = INF
	var launched_any: bool = false

	for i in range(salvo_count):
		var offset_fraction: float = (
			0.0 if salvo_count == 1
			else (float(i) / float(salvo_count - 1) - 0.5) * 2.0
		)
		var launch_position: PackedFloat64Array = _vector(
			launcher["position"][0],
			launcher["position"][1] + offset_fraction * spread_lm * LIGHT_MINUTE_M
		)
		var solution: Dictionary = TacticalMath.solve_intercept(
			predicted_position,
			launch_position,
			historical["velocity"],
			launcher["velocity"],
			off_speed_mps
		)
		if not solution.get("reachable", false):
			continue
		var intercept_time: float = solution["time_seconds"]
		if intercept_time <= 0.0:
			continue
		var aim_point: PackedFloat64Array = solution["aim_point"]
		var aim_vector: PackedFloat64Array = _vector(
			aim_point[0] - launch_position[0],
			aim_point[1] - launch_position[1]
		)
		var aim_distance: float = _vector_length(aim_vector)
		if aim_distance <= 0.0:
			continue
		var launch_velocity: PackedFloat64Array = _vector(
			launcher["velocity"][0] + aim_vector[0] / aim_distance * off_speed_mps,
			launcher["velocity"][1] + aim_vector[1] / aim_distance * off_speed_mps
		)
		var missile_id: String = "offensive_missile_s%d_%d" % [_offensive_salvo_seq, i]
		_simulation.register_entity(
			missile_id,
			launch_position,
			launch_velocity,
			_vector(0.0, 0.0)
		)
		var intercept_lm: Vector2 = _relative_light_minutes(aim_point, flagship["position"])
		var abs_intercept_time: float = _simulation.sim_time_seconds + intercept_time
		_offensive_missiles.append({
			"id": missile_id,
			"state": OffensiveMissileState.IN_FLIGHT,
			"origin_lm": _relative_light_minutes(launch_position, flagship["position"]),
			"origin_m": launch_position.duplicate(),
			"intercept_position_lm": intercept_lm,
			"target_m": aim_point.duplicate(),
			"intercept_time": abs_intercept_time
		})
		if abs_intercept_time < earliest_intercept_time:
			earliest_intercept_time = abs_intercept_time
			_offensive_intercept_position_lm = intercept_lm
		launched_any = true

	if not launched_any:
		push_error("No intercept solution available for forward destroyer wing.")
		offensive_missile_state = OffensiveMissileState.FAILED
		return

	_offensive_missile_intercept_time = earliest_intercept_time
	offensive_missile_state = OffensiveMissileState.IN_FLIGHT


func is_active_sensors() -> bool:
	return sensor_mode == SensorMode.ACTIVE


func get_sensor_mode_name() -> String:
	return "ACTIVE" if sensor_mode == SensorMode.ACTIVE else "PASSIVE"


func get_sensor_order_status() -> String:
	return (
		"TRANSMITTING"
		if sensor_order_state == SensorOrderState.TRANSMITTING
		else "IDLE"
	)


func get_sensor_order_remaining_seconds() -> float:
	if sensor_order_state != SensorOrderState.TRANSMITTING:
		return 0.0
	return maxf(0.0, _sensor_order_delivery_time - _simulation.sim_time_seconds)


func can_toggle_sensor_mode() -> bool:
	return sensor_order_state == SensorOrderState.IDLE


func toggle_sensor_mode() -> bool:
	var target_mode: int = (
		SensorMode.PASSIVE
		if sensor_mode == SensorMode.ACTIVE
		else SensorMode.ACTIVE
	)
	return request_sensor_mode(target_mode)


func request_sensor_mode(target_mode: int) -> bool:
	if sensor_order_state != SensorOrderState.IDLE or target_mode == sensor_mode:
		return false
	sensor_order_state = SensorOrderState.TRANSMITTING
	_pending_sensor_mode = target_mode
	_sensor_order_delivery_time = (
		_simulation.sim_time_seconds + ORDER_RESOLUTION_SECONDS
	)
	return true


func set_enemy_ew_strengths(jammer_strength: float, decoy_strength: float) -> void:
	assert(jammer_strength >= 0.0, "Jammer strength must not be negative.")
	assert(decoy_strength >= 0.0, "Decoy strength must not be negative.")
	_scenario_enemy_jammer_strength = jammer_strength
	_scenario_enemy_decoy_strength = decoy_strength
	_recalculate_ew_state()


func get_track_quality() -> float:
	return TacticalMath.track_quality(
		sensor_strength,
		enemy_jammer_strength,
		enemy_decoy_strength,
		background_noise
	)


func get_ew_summary() -> Dictionary:
	return {
		"sensor_mode": get_sensor_mode_name(),
		"sensor_order_status": get_sensor_order_status(),
		"sensor_order_remaining_seconds": get_sensor_order_remaining_seconds(),
		"pending_sensor_mode": (
			"ACTIVE" if _pending_sensor_mode == SensorMode.ACTIVE else "PASSIVE"
		),
		"sensor_strength": sensor_strength,
		"enemy_jammer_strength": enemy_jammer_strength,
		"enemy_decoy_strength": enemy_decoy_strength,
		"background_noise": background_noise,
		"track_quality": get_track_quality(),
		"hit_probability": _counter_missile_hit_probability,
		"task_group_exposed": task_group_exposed,
		"enemy_counter_ew_active": enemy_counter_ew_active
	}


func _recalculate_ew_state() -> void:
	sensor_strength = (
		mission_data.flagship_data.sensor_strength_active
		if sensor_mode == SensorMode.ACTIVE
		else mission_data.flagship_data.sensor_strength_passive
	)
	var base_jammer: float = _scenario_enemy_jammer_strength
	if forward_wing_defeated:
		base_jammer = maxf(0.0, base_jammer - mission_data.forward_wing_defeated_jammer_reduction)
	enemy_jammer_strength = base_jammer + (
		mission_data.exposed_counter_ew_jammer_bonus if enemy_counter_ew_active else 0.0
	)
	enemy_decoy_strength = _scenario_enemy_decoy_strength
	var quality: float = get_track_quality()
	if (
		counter_missile_state != CounterMissileState.INTERCEPTED
		and counter_missile_state != CounterMissileState.MISSED
	):
		_counter_missile_hit_probability = TacticalMath.hit_probability(
			mission_data.counter_missile_data.base_hit_probability,
			quality
		)
	if (
		offensive_missile_state != OffensiveMissileState.HIT
		and offensive_missile_state != OffensiveMissileState.MISSED
	):
		_offensive_missile_hit_probability = TacticalMath.hit_probability(
			mission_data.offensive_missile_data.base_hit_probability,
			quality
		)
	if (
		warspite_salvo_state != OffensiveMissileState.HIT
		and warspite_salvo_state != OffensiveMissileState.MISSED
	):
		_warspite_salvo_hit_probability = TacticalMath.hit_probability(
			0.80,
			quality
		)


func _update_ew_events() -> void:
	if (
		sensor_order_state == SensorOrderState.TRANSMITTING
		and _simulation.sim_time_seconds
		>= _sensor_order_delivery_time - ORDER_TIME_EPSILON
	):
		sensor_mode = _pending_sensor_mode
		sensor_order_state = SensorOrderState.IDLE
		if sensor_mode == SensorMode.ACTIVE:
			task_group_exposed = true
			if _first_active_emission_time < 0.0:
				_first_active_emission_time = _simulation.sim_time_seconds
		_recalculate_ew_state()

	if (
		task_group_exposed
		and not enemy_counter_ew_active
		and _first_active_emission_time >= 0.0
		and _simulation.sim_time_seconds
		>= _first_active_emission_time + COUNTER_EW_LIGHT_DELAY_SECONDS - ORDER_TIME_EPSILON
	):
		enemy_counter_ew_active = true
		_recalculate_ew_state()


func get_presented_aspect_name() -> String:
	match presented_aspect:
		PresentedAspect.PORT:
			return "PORT"
		PresentedAspect.STARBOARD:
			return "STARBOARD"
		PresentedAspect.AFT:
			return "AFT"
	return "FORE"


func get_aspect_order_status() -> String:
	return (
		"TRANSMITTING"
		if aspect_order_state == AspectOrderState.TRANSMITTING
		else "IDLE"
	)


func get_aspect_order_remaining_seconds() -> float:
	if aspect_order_state != AspectOrderState.TRANSMITTING:
		return 0.0
	return maxf(0.0, _aspect_order_delivery_time - _simulation.sim_time_seconds)


func can_order_present_aspect(target_aspect: int) -> bool:
	return (
		alert_state == AlertState.BATTLE_STATIONS
		and aspect_order_state == AspectOrderState.IDLE
		and target_aspect != presented_aspect
	)


func order_present_aspect(target_aspect: int) -> bool:
	if not can_order_present_aspect(target_aspect):
		return false
	aspect_order_state = AspectOrderState.TRANSMITTING
	_pending_aspect = target_aspect
	_aspect_order_delivery_time = (
		_simulation.sim_time_seconds + ORDER_RESOLUTION_SECONDS
	)
	return true


func get_intercept_course_name(course: int = -1) -> String:
	var c: int = intercept_course if course < 0 else course
	match c:
		InterceptCourse.FLANK_INTERCEPT:
			return "FLANK_INTERCEPT"
		InterceptCourse.BROADSIDE_CLOSURE:
			return "BROADSIDE_CLOSURE"
		InterceptCourse.HOLD_COURSE:
			return "HOLD_COURSE"
		InterceptCourse.HYPER_OUT:
			return "HYPER_OUT"
		InterceptCourse.ORBIT_CALEDON:
			return "ORBIT_CALEDON"
		InterceptCourse.CUSTOM_WAYPOINT:
			return "CUSTOM_WAYPOINT"
		InterceptCourse.TURNOVER_BRAKE:
			return "TURNOVER_BRAKE"
	return "NONE"


func get_intercept_order_status() -> String:
	match intercept_order_state:
		InterceptOrderState.TRANSMITTING:
			return "TRANSMITTING"
		InterceptOrderState.ACTIVE:
			return "ACTIVE"
	return "IDLE"


func get_intercept_order_remaining_seconds() -> float:
	if intercept_order_state != InterceptOrderState.TRANSMITTING:
		return 0.0
	return maxf(0.0, _intercept_order_delivery_time - _simulation.sim_time_seconds)


func can_plot_cruiser_intercept() -> bool:
	if mission_outcome != MissionOutcome.IN_PROGRESS:
		return false
	var cruisers_reported: bool = (
		_simulation.sim_time_seconds >= mission_data.cruiser_report_time_seconds - ORDER_TIME_EPSILON
		and not are_cruisers_neutralized()
	)
	var destroyers_reported: bool = (
		_simulation.sim_time_seconds >= mission_data.destroyer_report_time_seconds - ORDER_TIME_EPSILON
		and not forward_wing_defeated
	)
	return cruisers_reported or destroyers_reported


func can_order_intercept_course(target_course: int) -> bool:
	if target_course == InterceptCourse.HYPER_OUT:
		return (
			mission_outcome == MissionOutcome.IN_PROGRESS
			and intercept_order_state != InterceptOrderState.TRANSMITTING
			and intercept_course != InterceptCourse.HYPER_OUT
		)
	if target_course == InterceptCourse.ORBIT_CALEDON:
		return can_order_caledon_orbit()
	var alert_ok: bool = (alert_state == AlertState.BATTLE_STATIONS) or is_operation_starfall() or is_ghost_trail()
	return (
		alert_ok
		and can_plot_cruiser_intercept()
		and intercept_order_state != InterceptOrderState.TRANSMITTING
		and target_course != intercept_course
		and target_course != InterceptCourse.NONE
	)


func are_cruisers_neutralized() -> bool:
	return (
		cruiser_group_state == CruiserGroupState.DESTROYED
		or cruiser_group_state == CruiserGroupState.SURRENDERED
		or cruiser_group_state == CruiserGroupState.HYPERED_OUT
	)


func get_cruiser_group_state_name() -> String:
	match cruiser_group_state:
		CruiserGroupState.DISENGAGING:
			return "DISENGAGING"
		CruiserGroupState.DESTROYED:
			return "DESTROYED"
		CruiserGroupState.SURRENDERED:
			return "SURRENDERED"
		CruiserGroupState.HYPERED_OUT:
			return "HYPERED_OUT"
	return "ACTIVE"


func get_cruiser_live_range_lm() -> float:
	var flagship: Dictionary = _simulation.get_entity_state("warspite")
	var cruisers: Dictionary = _simulation.get_entity_state("cruisers")
	return _relative_light_minutes(cruisers["position"], flagship["position"]).length()


func get_target_live_range_lm(contact_id: String) -> float:
	var flagship: Dictionary = _simulation.get_entity_state("warspite")
	var entity_id: String = ""
	if contact_id == "cruisers":
		entity_id = "cruisers"
	elif contact_id == "destroyers":
		entity_id = "forward_wing"
	elif is_ghost_trail() and contact_id == "convoy_alpha":
		entity_id = "convoy_alpha"
	elif is_ghost_trail() and contact_id == "convoy_beta":
		entity_id = "convoy_beta"
	else:
		return INF
	var target: Dictionary = _simulation.get_entity_state(entity_id)
	return _relative_light_minutes(target["position"], flagship["position"]).length()


func get_tactical_options_for_target(contact_id: String) -> Array[Dictionary]:
	# General rule-based Fire-Control evaluator decoupled from mission scripting:
	# evaluates each friendly battery against the designated target's live range, status, magazines & reload progress.
	var options: Array[Dictionary] = []
	var is_destroyers: bool = (contact_id == "destroyers")
	var is_cruisers: bool = (contact_id == "cruisers")
	if not is_destroyers and not is_cruisers:
		return options

	var report: Dictionary = get_contact_report(contact_id)
	if not report.get("available", false):
		return options
	if is_destroyers and forward_wing_defeated:
		return options
	if is_cruisers and (are_cruisers_neutralized() or (is_ghost_trail() and not gamma_unmasked)):
		return options

	var live_range: float = get_target_live_range_lm(contact_id)
	var battle_ready: bool = (alert_state == AlertState.BATTLE_STATIONS)
	var reload_total: float = maxf(1.0, mission_data.salvo_reload_seconds)

	# 1. Escort Strike Missiles (RANS Gallant — effective against destroyer/light targets within 4.0 lm, or 12.0 lm in Ghost Trail)
	if is_destroyers:
		var max_r: float = 12.0 if is_ghost_trail() else 4.0
		var reload_rem: float = get_offensive_reload_remaining_seconds()
		var ready: bool = can_fire_offensive_salvo()
		var pct: float = 100.0
		var btn_txt: String = "FIRE ESCORT STRIKE (×%d)  ·  P=%.0f%%" % [
			mission_data.offensive_missile_data.salvo_size,
			get_offensive_salvo_hit_probability() * 100.0
		]
		var accent: String = "GHOST"
		if offensive_salvos_remaining <= 0 and not (is_ghost_trail() and warspite_salvos_remaining > 0):
			pct = 0.0
			btn_txt = "MAGAZINES DEPLETED (0/%d)" % mission_data.offensive_salvo_charges
			accent = "MUTED"
		elif offensive_missile_state == OffensiveMissileState.TRANSMITTING:
			var rem_t: float = get_offensive_salvo_transmission_remaining_seconds()
			pct = clampf((1.0 - rem_t / maxf(1.0, mission_data.order_resolution_seconds)) * 100.0, 5.0, 99.0)
			btn_txt = "TRANSMITTING ORDER (%.0f%%)  ·  %s" % [pct, _format_duration(rem_t)]
			accent = "PREDICTION"
		elif offensive_missile_state == OffensiveMissileState.IN_FLIGHT:
			pct = 100.0
			btn_txt = "SALVO IN FLIGHT  ·  ETA %s" % _format_duration(get_offensive_salvo_eta_remaining_seconds())
			accent = "GHOST"
		elif reload_rem > ORDER_TIME_EPSILON:
			pct = clampf((1.0 - reload_rem / reload_total) * 100.0, 0.0, 99.0)
			btn_txt = "RELOADING TUBES (%.0f%%)  ·  %s" % [pct, _format_duration(reload_rem)]
			accent = "PREDICTION"
		elif live_range > max_r:
			pct = clampf((max_r / maxf(live_range, 0.1)) * 100.0, 5.0, 99.0)
			btn_txt = "CLOSING TO RANGE (%.0f%%)  ·  %.2f / %.1f lm" % [pct, live_range, max_r]
			accent = "MUTED"
		elif not battle_ready:
			pct = 0.0
			btn_txt = "RAISE BATTLE STATIONS TO FIRE"
			accent = "ALERT"
		options.append({
			"weapon_id": "ESCORT_STRIKE",
			"title": "ESCORT STRIKE  (RANS GALLANT)",
			"button_text": btn_txt,
			"readiness_pct": pct,
			"ready": ready,
			"status_text": "MAG %d/%d  ·  RANGE %.2f / %.1f lm  ·  %s" % [
				offensive_salvos_remaining,
				mission_data.offensive_salvo_charges,
				live_range,
				max_r,
				get_offensive_salvo_status_text()
			],
			"accent": accent
		})

	# 2. Flagship Heavy Broadside (RANS Warspite — effective against capital ships within 7.0 lm)
	if is_cruisers:
		var max_b: float = WARSPITE_BROADSIDE_RANGE_LM
		var w_reload: float = get_warspite_reload_remaining_seconds()
		var w_ready: bool = can_fire_warspite_broadside()
		var w_pct: float = 100.0
		var w_btn: String = "FIRE WARSPITE BROADSIDE (×%d)  ·  P=%.0f%%" % [
			WARSPITE_BROADSIDE_SALVO_SIZE,
			get_offensive_salvo_hit_probability() * 100.0
		]
		var w_accent: String = "FRIENDLY"
		if warspite_salvos_remaining <= 0:
			w_pct = 0.0
			w_btn = "BROADSIDE MAGAZINES DEPLETED (0/%d)" % mission_data.warspite_salvo_charges
			w_accent = "MUTED"
		elif warspite_salvo_state == OffensiveMissileState.TRANSMITTING:
			var rem_w: float = get_warspite_broadside_transmission_remaining_seconds()
			w_pct = clampf((1.0 - rem_w / maxf(1.0, mission_data.order_resolution_seconds)) * 100.0, 5.0, 99.0)
			w_btn = "TRANSMITTING BROADSIDE (%.0f%%)  ·  %s" % [w_pct, _format_duration(rem_w)]
			w_accent = "PREDICTION"
		elif warspite_salvo_state == OffensiveMissileState.IN_FLIGHT:
			w_pct = 100.0
			w_btn = "BROADSIDE IN FLIGHT  ·  ETA %s" % _format_duration(get_warspite_broadside_eta_remaining_seconds())
			w_accent = "FRIENDLY"
		elif w_reload > ORDER_TIME_EPSILON:
			w_pct = clampf((1.0 - w_reload / reload_total) * 100.0, 0.0, 99.0)
			w_btn = "RELOADING BROADSIDES (%.0f%%)  ·  %s" % [w_pct, _format_duration(w_reload)]
			w_accent = "PREDICTION"
		elif live_range > max_b:
			w_pct = clampf((max_b / maxf(live_range, 0.1)) * 100.0, 5.0, 99.0)
			w_btn = "CLOSING TO BROADSIDE RANGE (%.0f%%)  ·  %.2f / %.1f lm" % [w_pct, live_range, max_b]
			w_accent = "MUTED"
		elif not battle_ready:
			w_pct = 0.0
			w_btn = "RAISE BATTLE STATIONS TO FIRE"
			w_accent = "ALERT"
		options.append({
			"weapon_id": "WARSPITE_BROADSIDE",
			"title": "HEAVY BROADSIDE  (RANS WARSPITE)",
			"button_text": w_btn,
			"readiness_pct": w_pct,
			"ready": w_ready,
			"status_text": "MAG %d/%d  ·  RANGE %.2f / %.1f lm  ·  SIDEWALL: %s" % [
				warspite_salvos_remaining,
				mission_data.warspite_salvo_charges,
				live_range,
				max_b,
				get_presented_aspect_name()
			],
			"accent": w_accent
		})

		# 3. Close-Range Energy Batteries (Lasers / Grasers — auto-engages <= 1.5 lm)
		var e_max: float = ENERGY_WEAPON_RANGE_LM
		var e_pct: float = 100.0 if live_range <= e_max else clampf((e_max / maxf(live_range, 0.1)) * 100.0, 5.0, 99.0)
		var e_btn: String = (
			"ENERGY BATTERIES AUTO-ENGAGING (100%)"
			if energy_weapons_firing
			else "ENERGY RANGE READINESS (%.0f%%)  ·  %.2f / %.1f lm" % [e_pct, live_range, e_max]
		)
		options.append({
			"weapon_id": "ENERGY_BATTERIES",
			"title": "CLOSE-RANGE LASERS / GRASERS  (AUTOMATIC)",
			"button_text": e_btn,
			"readiness_pct": e_pct,
			"ready": false,
			"status_text": (
				"POINT-BLANK DUEL ACTIVE — ENEMY RETURNING ENERGY FIRE"
				if enemy_energy_weapons_firing
				else "Auto-fires within %.1f lm (no ammunition required)." % e_max
			),
			"accent": "FRIENDLY" if energy_weapons_firing else "MUTED"
		})

	return options


func execute_tactical_weapon(weapon_id: String, contact_id: String) -> bool:
	if weapon_id == "ESCORT_STRIKE" and contact_id == "destroyers":
		return fire_offensive_salvo()
	if weapon_id == "WARSPITE_BROADSIDE" and contact_id == "cruisers":
		return fire_warspite_broadside()
	return false


func get_warspite_reload_remaining_seconds() -> float:
	if _warspite_reload_ready_time < 0.0:
		return 0.0
	return maxf(0.0, _warspite_reload_ready_time - _simulation.sim_time_seconds)


func get_warspite_broadside_transmission_remaining_seconds() -> float:
	if warspite_salvo_state != OffensiveMissileState.TRANSMITTING:
		return 0.0
	return maxf(0.0, _warspite_salvo_launch_time - _simulation.sim_time_seconds)


func get_warspite_broadside_eta_remaining_seconds() -> float:
	if warspite_salvo_state != OffensiveMissileState.IN_FLIGHT:
		return 0.0
	return maxf(0.0, _warspite_salvo_intercept_time - _simulation.sim_time_seconds)


func can_fire_warspite_broadside() -> bool:
	if is_ghost_trail() and not gamma_unmasked:
		return false
	var arc_ok: bool = (not bearing_driven_aspect) or is_broadside_bearing_on_cruisers()
	return (
		alert_state == AlertState.BATTLE_STATIONS
		and mission_outcome == MissionOutcome.IN_PROGRESS
		and _simulation.sim_time_seconds >= mission_data.cruiser_report_time_seconds - ORDER_TIME_EPSILON
		and not are_cruisers_neutralized()
		and get_cruiser_live_range_lm() <= WARSPITE_BROADSIDE_RANGE_LM
		and warspite_salvos_remaining > 0
		and warspite_salvo_state != OffensiveMissileState.TRANSMITTING
		and warspite_salvo_state != OffensiveMissileState.IN_FLIGHT
		and get_warspite_reload_remaining_seconds() <= ORDER_TIME_EPSILON
		and arc_ok
	)


func fire_warspite_broadside() -> bool:
	if not can_fire_warspite_broadside():
		return false
	tot_salvo_bonus_active = false
	warspite_salvos_remaining -= 1
	warspite_salvo_state = OffensiveMissileState.TRANSMITTING
	var delay_s: float = get_effective_order_resolution_seconds()
	_warspite_salvo_launch_time = _simulation.sim_time_seconds + delay_s
	var fc_reload_mul: float = 1.0 + (1.0 - subsys_fire_control_hp / 100.0) * 0.45
	_warspite_reload_ready_time = (
		_warspite_salvo_launch_time + mission_data.salvo_reload_seconds * fc_reload_mul
	)
	return true


func can_fire_tot_salvo() -> bool:
	return (
		can_fire_warspite_broadside()
		and (warspite_salvos_remaining >= 2 or offensive_salvos_remaining >= 1)
	)


func fire_tot_salvo() -> bool:
	if not can_fire_tot_salvo():
		return false
	tot_salvo_bonus_active = true
	tot_salvos_fired += 1
	warspite_salvos_remaining -= 1
	if warspite_salvos_remaining >= 1:
		warspite_salvos_remaining -= 1
	else:
		offensive_salvos_remaining -= 1
	warspite_salvo_state = OffensiveMissileState.TRANSMITTING
	var delay_s: float = get_effective_order_resolution_seconds()
	_warspite_salvo_launch_time = _simulation.sim_time_seconds + delay_s
	var fc_reload_mul: float = 1.0 + (1.0 - subsys_fire_control_hp / 100.0) * 0.45
	_warspite_reload_ready_time = (
		_warspite_salvo_launch_time + mission_data.salvo_reload_seconds * fc_reload_mul
	)
	return true


func get_warspite_broadside_status_text() -> String:
	var mag_tag: String = "MAG %d/%d" % [warspite_salvos_remaining, mission_data.warspite_salvo_charges]
	if are_cruisers_neutralized():
		return "CRUISERS NEUTRALIZED (%s)" % get_cruiser_group_state_name()
	match warspite_salvo_state:
		OffensiveMissileState.TRANSMITTING:
			return "BROADSIDE TRANSMITTING  ·  %s  ·  P=%.0f%%  ·  %s" % [
				_format_duration(get_warspite_broadside_transmission_remaining_seconds()),
				_warspite_salvo_hit_probability * 100.0,
				mag_tag
			]
		OffensiveMissileState.IN_FLIGHT:
			return "CRUISER BROADSIDE ETA  ·  %s  ·  P=%.0f%%  ·  %s" % [
				_format_duration(get_warspite_broadside_eta_remaining_seconds()),
				_warspite_salvo_hit_probability * 100.0,
				mag_tag
			]
	if _simulation.sim_time_seconds < mission_data.cruiser_report_time_seconds - ORDER_TIME_EPSILON:
		return "NO HOSTILE CAPITAL TARGETS TRACKED  ·  " + mag_tag
	var live_range: float = get_cruiser_live_range_lm()
	if live_range > WARSPITE_BROADSIDE_RANGE_LM:
		return "CRUISERS OUT OF RANGE (%.2f / %.1f lm) — PLOT INTERCEPT" % [
			live_range,
			WARSPITE_BROADSIDE_RANGE_LM
		]
	if bearing_driven_aspect and not is_broadside_bearing_on_cruisers():
		return "UNMASK BROADSIDE — TURN ≥32° OFF TARGET BEARING (%.0f°)  ·  %s" % [
			absf(get_relative_bearing_to_cruisers_deg()),
			mag_tag
		]
	if warspite_salvos_remaining <= 0:
		return "BROADSIDE MAGAZINES DEPLETED — CLOSE TO ENERGY RANGE (1.5 lm)"
	var reload_rem: float = get_warspite_reload_remaining_seconds()
	if reload_rem > ORDER_TIME_EPSILON:
		return "RELOADING BROADSIDES  ·  %s  ·  %s" % [_format_duration(reload_rem), mag_tag]
	if alert_state != AlertState.BATTLE_STATIONS:
		return "RAISE BATTLE STATIONS  ·  BROADSIDE P=%.0f%%  ·  %s" % [
			_warspite_salvo_hit_probability * 100.0,
			mag_tag
		]
	return "WARSPITE BROADSIDE READY (×%d)  ·  P=%.0f%%  ·  %s" % [
		WARSPITE_BROADSIDE_SALVO_SIZE,
		_warspite_salvo_hit_probability * 100.0,
		mag_tag
	]


func _launch_warspite_broadside() -> void:
	var cruisers: Dictionary = _simulation.get_entity_state("cruisers")
	var flagship: Dictionary = _simulation.get_entity_state("warspite")
	var speed_mps: float = mission_data.offensive_missile_data.speed_c * LIGHT_SPEED_MPS
	_warspite_salvo_seq += 1
	var earliest_intercept: float = INF
	var launched_any: bool = false
	var is_tot: bool = tot_salvo_bonus_active
	tot_salvo_bonus_active = false
	var salvo_count: int = WARSPITE_BROADSIDE_SALVO_SIZE + (4 if is_tot else 0)
	var hit_bonus: float = 0.18 if is_tot else 0.0
	for i in range(salvo_count):
		var offset_fraction: float = (float(i) / float(maxi(1, salvo_count - 1)) - 0.5) * 2.0
		var launch_pos: PackedFloat64Array = _vector(
			flagship["position"][0],
			flagship["position"][1] + offset_fraction * 0.06 * LIGHT_MINUTE_M
		)
		var solution: Dictionary = TacticalMath.solve_intercept(
			cruisers["position"],
			launch_pos,
			cruisers["velocity"],
			flagship["velocity"],
			speed_mps
		)
		if not solution.get("reachable", false):
			continue
		var intercept_time: float = solution["time_seconds"]
		if intercept_time <= 0.0:
			continue
		var aim_point: PackedFloat64Array = solution["aim_point"]
		var aim_vec: PackedFloat64Array = _vector(
			aim_point[0] - launch_pos[0],
			aim_point[1] - launch_pos[1]
		)
		var aim_dist: float = _vector_length(aim_vec)
		if aim_dist <= 0.0:
			continue
		var launch_vel: PackedFloat64Array = _vector(
			flagship["velocity"][0] + aim_vec[0] / aim_dist * speed_mps,
			flagship["velocity"][1] + aim_vec[1] / aim_dist * speed_mps
		)
		var missile_id: String = "warspite_broadside_s%d_%d" % [_warspite_salvo_seq, i]
		_simulation.register_entity(missile_id, launch_pos, launch_vel, _vector(0.0, 0.0))
		var intercept_lm: Vector2 = _relative_light_minutes(aim_point, flagship["position"])
		var abs_time: float = _simulation.sim_time_seconds + intercept_time
		_warspite_missiles.append({
			"id": missile_id,
			"state": OffensiveMissileState.IN_FLIGHT,
			"origin_lm": _relative_light_minutes(launch_pos, flagship["position"]),
			"intercept_position_lm": intercept_lm,
			"intercept_time": abs_time,
			"hit_bonus": hit_bonus
		})
		if abs_time < earliest_intercept:
			earliest_intercept = abs_time
			_warspite_intercept_position_lm = intercept_lm
		launched_any = true
	if not launched_any:
		warspite_salvo_state = OffensiveMissileState.FAILED
		return
	_warspite_salvo_intercept_time = earliest_intercept
	warspite_salvo_state = OffensiveMissileState.IN_FLIGHT
	if _enemy_cm_salvos_remaining > 0 and not are_cruisers_neutralized() and _enemy_cm_pending_launch_time < 0.0:
		# Vaelor Hegemony cruisers react after brief fire-control delay and ripple counter-missiles!
		var flight_dur: float = maxf(16.0, earliest_intercept - _simulation.sim_time_seconds)
		_enemy_cm_pending_launch_time = _simulation.sim_time_seconds + minf(14.0, flight_dur * 0.28)


func _launch_enemy_counter_missiles() -> void:
	_enemy_cm_pending_launch_time = -1.0
	if _enemy_cm_salvos_remaining <= 0 or are_cruisers_neutralized():
		return
	var live_targets: Array[Dictionary] = []
	for wmsl in _warspite_missiles:
		if wmsl["state"] == OffensiveMissileState.IN_FLIGHT:
			live_targets.append(wmsl)
	if live_targets.is_empty():
		return
	_enemy_cm_salvos_remaining -= 1
	_enemy_cm_salvo_seq += 1
	var flagship: Dictionary = _simulation.get_entity_state("warspite")
	var cruisers: Dictionary = _simulation.get_entity_state("cruisers")
	var count: int = mini(4, live_targets.size())
	var hit_p: float = 0.38 if sensor_mode == SensorMode.ACTIVE else 0.52
	for i in range(count):
		var target_msl: Dictionary = live_targets[i]
		var target_ent: Dictionary = _simulation.get_entity_state(target_msl["id"])
		var rem_time: float = maxf(6.0, target_msl["intercept_time"] - _simulation.sim_time_seconds)
		var meet_dt: float = clampf(rem_time * 0.62, 4.0, maxf(4.5, rem_time - 2.0))
		var meet_pos: PackedFloat64Array = _vector(
			target_ent["position"][0] + target_ent["velocity"][0] * meet_dt,
			target_ent["position"][1] + target_ent["velocity"][1] * meet_dt
		)
		var launch_pos: PackedFloat64Array = _vector(
			cruisers["position"][0],
			cruisers["position"][1] + (float(i) - float(count - 1) * 0.5) * 0.05 * LIGHT_MINUTE_M
		)
		var vel: PackedFloat64Array = _vector(
			(meet_pos[0] - launch_pos[0]) / meet_dt,
			(meet_pos[1] - launch_pos[1]) / meet_dt
		)
		var ecm_id: String = "enemy_cm_s%d_%d" % [_enemy_cm_salvo_seq, i]
		_simulation.register_entity(ecm_id, launch_pos, vel, _vector(0.0, 0.0))
		_enemy_counter_missiles.append({
			"id": ecm_id,
			"target_id": target_msl["id"],
			"state": CounterMissileState.IN_FLIGHT,
			"launch_pos_m": launch_pos,
			"meet_pos_m": meet_pos,
			"origin_lm": _relative_light_minutes(launch_pos, flagship["position"]),
			"intercept_position_lm": _relative_light_minutes(meet_pos, flagship["position"]),
			"intercept_time": _simulation.sim_time_seconds + meet_dt,
			"hit_probability": hit_p
		})


func apply_cruiser_damage(damage: float) -> void:
	if are_cruisers_neutralized() or damage <= 0.0:
		return
	var remaining: float = damage
	var absorbed: float = minf(cruiser_group_sidewall_hp, remaining)
	cruiser_group_sidewall_hp -= absorbed
	remaining -= absorbed
	if remaining > 0.0:
		cruiser_group_hull_hp = maxf(0.0, cruiser_group_hull_hp - remaining)
	_evaluate_cruiser_morale()


func can_hail_contact(contact_id: String) -> bool:
	return (
		mission_outcome == MissionOutcome.IN_PROGRESS
		and hail_state != HailState.IN_TRANSIT
		and get_available_contact_ids().has(contact_id)
	)


func get_hail_round_trip_seconds(contact_id: String) -> float:
	if contact_id == "inbound_salvo" or contact_id.begins_with("inbound_salvo:"):
		return 0.0
	var def: Dictionary = get_contact_definition(contact_id)
	return float(def.get("report_delay_seconds", 60.0)) * 2.0


func hail_contact(contact_id: String) -> bool:
	if not can_hail_contact(contact_id):
		return false
	hail_state = HailState.IN_TRANSIT
	hail_target_contact_id = contact_id
	hail_response_text = ""
	hail_unread = false
	_hail_reply_time_seconds = (
		_simulation.sim_time_seconds + get_hail_round_trip_seconds(contact_id)
	)
	return true


func get_hail_remaining_seconds() -> float:
	if hail_state != HailState.IN_TRANSIT:
		return 0.0
	return maxf(0.0, _hail_reply_time_seconds - _simulation.sim_time_seconds)


func mark_hail_read() -> void:
	hail_unread = false


func get_hail_summary() -> Dictionary:
	var state_name: String = "IDLE"
	match hail_state:
		HailState.IN_TRANSIT:
			state_name = "IN_TRANSIT"
		HailState.RESPONSE_RECEIVED:
			state_name = "RESPONSE_RECEIVED"
		HailState.NO_RESPONSE:
			state_name = "NO_RESPONSE"
	return {
		"state": state_name,
		"target_contact_id": hail_target_contact_id,
		"remaining_seconds": get_hail_remaining_seconds(),
		"response_text": hail_response_text,
		"unread": hail_unread
	}


func _update_hail_events() -> void:
	if (
		hail_state == HailState.IN_TRANSIT
		and _simulation.sim_time_seconds >= _hail_reply_time_seconds - ORDER_TIME_EPSILON
	):
		_resolve_hail_response()


func _resolve_hail_response() -> void:
	hail_unread = true
	if is_ghost_trail():
		if hail_target_contact_id == "convoy_alpha":
			convoy_alpha_scanned = true
			hail_state = HailState.RESPONSE_RECEIVED
			hail_response_text = (
				"[TALOS ORE HAULER 'IRON DRIFT'] \"Easy there, Republic cruiser! We're registered Talos bulk ore haulers "
				+ "bound for New Geneva Free-Port — transmitting manifest and transponder key now.\""
			)
			return
		if hail_target_contact_id == "convoy_beta":
			convoy_beta_scanned = true
			hail_state = HailState.RESPONSE_RECEIVED
			hail_response_text = (
				"[KSDF CORVETTE KCV-07] \"Republic warship, this convoy travels under the Kagura Neutrality Accord. "
				+ "Maintain a 2.0 lm exclusion zone — our PD grids are hot.\""
			)
			return
		if hail_target_contact_id == "cruisers" and not gamma_unmasked:
			scan_transponder("cruisers")
			hail_state = HailState.RESPONSE_RECEIVED
			hail_response_text = (
				"[ENCRYPTED DISTRESS BURST — 'STARLIGHT MERCHANT'] Transponder authentication FAILED! "
				+ "Cargo bays are blowing open — Vaelor Q-Ship burning hard for the Oakhaven hyper-limit!"
			)
			return
	if hail_target_contact_id == "ghost":
		hail_state = HailState.NO_RESPONSE
		hail_response_text = (
			"[STATIC — NO CARRIER] No reply on Republic diplomatic or emergency guard channels. "
			+ "Only intermittent gravity-wedge distortion."
		)
		return
	if hail_target_contact_id == "destroyers" and forward_wing_defeated:
		hail_state = HailState.NO_RESPONSE
		hail_response_text = "[NO SIGNAL] Forward destroyer wing is dark — no surviving comms carrier."
		return
	if hail_target_contact_id == "cruisers":
		if cruiser_group_state == CruiserGroupState.DESTROYED or cruiser_group_state == CruiserGroupState.HYPERED_OUT:
			hail_state = HailState.NO_RESPONSE
			hail_response_text = "[NO SIGNAL] Target group is dark or has left normal space."
			return
		if cruiser_group_state == CruiserGroupState.SURRENDERED:
			hail_state = HailState.RESPONSE_RECEIVED
			hail_response_text = (
				"[UNIDENTIFIED CRUISER] \"All weapons offline, wedges down! We strike our colors — "
				+ "hold your fire, Warspite.\""
			)
			return

	if _hail_rng.randf() < 0.35:
		hail_state = HailState.NO_RESPONSE
		hail_response_text = (
			"[NO ANSWER — RADIO SILENCE] Unidentified raiders ignore all diplomatic and guard-channel hails."
		)
		return

	hail_state = HailState.RESPONSE_RECEIVED
	match enemy_commander_personality:
		EnemyCommanderPersonality.CAUTIOUS:
			hail_response_text = (
				"[ENCRYPTED VOICE — NO TRANSPONDER] \"Save your diplomatic speeches, Warspite. "
				+ "You don't need to know who signed our orders — turn around before this gets expensive for both of us.\""
			)
		EnemyCommanderPersonality.FANATICAL:
			hail_response_text = (
				"[OPEN CHANNEL — NO TRANSPONDER] \"No names, no flags — only fire for Republic puppets. "
				+ "Keep your diplomats buckled in, Captain. We aren't leaving until Caledon burns.\""
			)
		_:
			hail_response_text = (
				"[SCRAMBLED VOICE — NO TRANSPONDER] \"Your transponders are loud and clear, Warspite, "
				+ "and your envoy's credentials mean nothing out here. Guess who we are from our missile telemetry.\""
			)


func get_enemy_commander_personality_name() -> String:
	match enemy_commander_personality:
		EnemyCommanderPersonality.CAUTIOUS:
			return "CAUTIOUS"
		EnemyCommanderPersonality.FANATICAL:
			return "FANATICAL"
	return "BALANCED"


func _init_enemy_commander_personality(mission_seed: int) -> void:
	var prng: RandomNumberGenerator = RandomNumberGenerator.new()
	prng.seed = mission_seed ^ 0x5A17
	var roll: int = prng.randi_range(0, 2)
	var jitter: float = prng.randf_range(-5.0, 5.0)
	set_enemy_commander_personality(roll, jitter)


func set_enemy_commander_personality(personality: int, threshold_jitter: float = 0.0) -> void:
	enemy_commander_personality = personality
	match personality:
		EnemyCommanderPersonality.CAUTIOUS:
			_cruiser_disengage_hull_threshold = clampf(70.0 + threshold_jitter, 55.0, 80.0)
			_cruiser_surrender_hull_threshold = clampf(40.0 + threshold_jitter, 25.0, 50.0)
			_cruiser_surrender_range_lm = 4.0
			_cruiser_retreats_when_winchester = true
		EnemyCommanderPersonality.FANATICAL:
			_cruiser_disengage_hull_threshold = clampf(22.0 + threshold_jitter, 12.0, 30.0)
			_cruiser_surrender_hull_threshold = clampf(12.0 + threshold_jitter, 5.0, 18.0)
			_cruiser_surrender_range_lm = 2.5
			_cruiser_retreats_when_winchester = false
		_:
			_cruiser_disengage_hull_threshold = clampf(55.0 + threshold_jitter, 45.0, 65.0)
			_cruiser_surrender_hull_threshold = clampf(30.0 + threshold_jitter, 20.0, 40.0)
			_cruiser_surrender_range_lm = 3.5
			_cruiser_retreats_when_winchester = true


func _evaluate_cruiser_morale() -> void:
	if are_cruisers_neutralized():
		return
	if cruiser_group_hull_hp <= 0.0:
		cruiser_group_state = CruiserGroupState.DESTROYED
		enemy_ai_state = EnemyAIState.RETREATING
		if is_operation_starfall():
			anvil_station_destroyed = true
		elif is_ghost_trail():
			if not shadow_fang_ambush_sprung or forward_wing_defeated:
				mission_outcome = MissionOutcome.VICTORY
				last_defense_outcome = "GAMMA_DESTROYED_PARTIAL_INTEL"
			else:
				add_cic_log("TACTICAL", "VHN Q-SHIP DESTROYED — Defeat the VHN Shadow Fang Ambush Wing to salvage wreckage!", "INFO")
		return
	if is_operation_starfall():
		# Orbital drydock Depot 09 (Anvil Station) cannot disengage, surrender, or hyper out!
		return
	if is_ghost_trail():
		# Convoy Gamma surrenders & cuts drives once crippled below 35% hull (watch out for ToT overkill!)
		if gamma_unmasked and cruiser_group_hull_hp <= 35.0:
			cruiser_group_state = CruiserGroupState.SURRENDERED
			enemy_ai_state = EnemyAIState.RETREATING
			_simulation.set_entity_acceleration("cruisers", _vector(0.0, 0.0))
			add_cic_log("TACTICAL", "VHN Q-SHIP 'STARLIGHT' DRIVES CRIPPLED — Launch RANS Talon-1 in FLAG COMMS to capture nav-core!", "SUCCESS")
		return
	var live_range: float = get_cruiser_live_range_lm()
	if (
		cruiser_group_hull_hp <= _cruiser_surrender_hull_threshold
		and live_range <= _cruiser_surrender_range_lm
	):
		cruiser_group_state = CruiserGroupState.SURRENDERED
		enemy_ai_state = EnemyAIState.RETREATING
		return
	var winchester_retreat: bool = (
		_cruiser_retreats_when_winchester
		and _all_scheduled_waves_launched()
		and get_salvo_summary()["enemy_inbound"] == 0
		and forward_wing_defeated
	)
	if (
		cruiser_group_state == CruiserGroupState.ACTIVE
		and (cruiser_group_hull_hp <= _cruiser_disengage_hull_threshold or winchester_retreat)
	):
		cruiser_group_state = CruiserGroupState.DISENGAGING
		_cruiser_disengage_start_time = _simulation.sim_time_seconds
		enemy_ai_state = EnemyAIState.RETREATING


func can_order_caledon_orbit() -> bool:
	if is_operation_starfall() or is_ghost_trail():
		return false
	return (
		mission_outcome == MissionOutcome.IN_PROGRESS
		and are_cruisers_neutralized()
		and get_salvo_summary()["enemy_inbound"] == 0
		and intercept_order_state != InterceptOrderState.TRANSMITTING
		and intercept_course != InterceptCourse.ORBIT_CALEDON
	)


func order_caledon_orbit() -> bool:
	return order_intercept_course(InterceptCourse.ORBIT_CALEDON)


func get_caledon_orbit_eta_seconds() -> float:
	var flagship: Dictionary = _simulation.get_entity_state("warspite")
	var planet_x_m: float = 10.0 * LIGHT_MINUTE_M
	var dx: float = planet_x_m - flagship["position"][0]
	var dy: float = -flagship["position"][1]
	var dist_m: float = maxf(0.0, sqrt(dx * dx + dy * dy) - CALEDON_ORBIT_RADIUS_LM * LIGHT_MINUTE_M)
	if dist_m <= 0.0:
		return 0.0
	var speed: float = maxf(0.0, flagship["velocity"][0])
	var accel_time: float = maxf(0.0, (HYPER_BURN_MAX_SPEED_MPS - speed) / HYPER_BURN_ACCELERATION_MPS2)
	var accel_dist: float = speed * accel_time + 0.5 * HYPER_BURN_ACCELERATION_MPS2 * accel_time * accel_time
	if dist_m <= accel_dist:
		return (-speed + sqrt(speed * speed + 2.0 * HYPER_BURN_ACCELERATION_MPS2 * dist_m)) / HYPER_BURN_ACCELERATION_MPS2
	return accel_time + (dist_m - accel_dist) / HYPER_BURN_MAX_SPEED_MPS


func is_auto_warp_allowed() -> bool:
	if is_hyper_out_fast_forward_allowed():
		return true
	return (
		mission_outcome == MissionOutcome.IN_PROGRESS
		and intercept_order_state == InterceptOrderState.ACTIVE
		and intercept_course == InterceptCourse.ORBIT_CALEDON
		and are_cruisers_neutralized()
		and get_salvo_summary()["enemy_inbound"] == 0
	)


func get_effective_time_multiplier(player_multiplier: float) -> float:
	if not is_auto_warp_allowed():
		return player_multiplier
	if intercept_course == InterceptCourse.ORBIT_CALEDON:
		return ORBIT_WARP_TIME_MULTIPLIER
	return HYPER_WARP_TIME_MULTIPLIER


func order_hyper_out() -> bool:
	return order_intercept_course(InterceptCourse.HYPER_OUT)


func get_hyper_limit_eta_seconds() -> float:
	var flagship: Dictionary = _simulation.get_entity_state("warspite")
	var target_x_m: float = HYPER_LIMIT_X_LM * LIGHT_MINUTE_M
	var remaining_m: float = maxf(0.0, flagship["position"][0] - target_x_m)
	if remaining_m <= 0.0:
		return 0.0
	var current_escape_speed: float = maxf(0.0, -flagship["velocity"][0])
	var accel_time: float = maxf(
		0.0,
		(HYPER_BURN_MAX_SPEED_MPS - current_escape_speed) / HYPER_BURN_ACCELERATION_MPS2
	)
	var accel_dist: float = (
		current_escape_speed * accel_time
		+ 0.5 * HYPER_BURN_ACCELERATION_MPS2 * accel_time * accel_time
	)
	if remaining_m <= accel_dist:
		return (
			-current_escape_speed
			+ sqrt(
				current_escape_speed * current_escape_speed
				+ 2.0 * HYPER_BURN_ACCELERATION_MPS2 * remaining_m
			)
		) / HYPER_BURN_ACCELERATION_MPS2
	return accel_time + (remaining_m - accel_dist) / HYPER_BURN_MAX_SPEED_MPS


func is_hyper_out_fast_forward_allowed() -> bool:
	return (
		mission_outcome == MissionOutcome.IN_PROGRESS
		and intercept_order_state == InterceptOrderState.ACTIVE
		and intercept_course == InterceptCourse.HYPER_OUT
		and not hyper_out_contested
	)


func _evaluate_hyper_out_contested() -> bool:
	var eta: float = get_hyper_limit_eta_seconds()
	var escape_time: float = _simulation.sim_time_seconds + eta
	for enemy_msl in _enemy_missiles:
		if enemy_msl["state"] == EnemyMissileState.INBOUND and enemy_msl["impact_time"] <= escape_time:
			return true
	if (
		not _wave_1_launched
		and mission_data.enemy_missile_data.salvo_size > 0
		and mission_data.enemy_launch_time_seconds < mission_data.enemy_impact_time_seconds
		and mission_data.enemy_impact_time_seconds <= escape_time
	):
		return true
	if (
		mission_data.flank_salvo_size > 0
		and not forward_wing_defeated
		and not flank_salvo_launched
		and not flank_salvo_prevented
		and mission_data.flank_impact_time_seconds <= escape_time
	):
		return true
	if (
		mission_data.wave_2_salvo_size > 0
		and not _wave_2_launched
		and mission_data.wave_2_impact_time_seconds <= escape_time
	):
		return true
	return false


func order_intercept_course(target_course: int) -> bool:
	if not can_order_intercept_course(target_course):
		return false
	intercept_order_state = InterceptOrderState.TRANSMITTING
	_pending_intercept_course = target_course
	_intercept_order_delivery_time = (
		_simulation.sim_time_seconds + mission_data.order_resolution_seconds
	)
	return true


func get_intercept_options() -> Array[Dictionary]:
	if not can_plot_cruiser_intercept():
		return []
	var target_report: Dictionary = get_contact_report("cruisers")
	if not target_report.get("available", false) or are_cruisers_neutralized():
		target_report = get_contact_report("destroyers")
	if not target_report.get("available", false):
		return []
	var target_lm: Vector2 = target_report["predicted_position_lm"]
	var options: Array[Dictionary] = []

	var elapsed_on_course: float = (
		maxf(0.0, _simulation.sim_time_seconds - _intercept_activation_time)
		if intercept_order_state == InterceptOrderState.ACTIVE and _intercept_activation_time >= 0.0
		else 0.0
	)

	var to_target_dir: Vector2 = target_lm.normalized() if target_lm.length_squared() > 1.0e-6 else Vector2.RIGHT
	var perp: Vector2 = Vector2(-to_target_dir.y, to_target_dir.x)

	# OPT 1 (Center / Red): High-G Direct Intercept — meets enemy closing to engage or holding ambush
	var direct_end: Vector2 = target_lm - to_target_dir * 0.9
	var flank_pts: Array[Vector2] = [
		Vector2.ZERO,
		direct_end * 0.35,
		direct_end * 0.70,
		direct_end
	]
	options.append({
		"course": InterceptCourse.FLANK_INTERCEPT,
		"id": "FLANK_INTERCEPT",
		"short_label": "OPT 2: DIRECT RAID" if is_operation_starfall() else "OPT 2: DIRECT",
		"title": "DIRECT RAID APPROACH (ANVIL STATION)" if is_operation_starfall() else "HIGH-G DIRECT INTERCEPT",
		"waypoints_lm": flank_pts,
		"intercept_point_lm": direct_end,
		"eta_seconds": _estimate_intercept_eta_seconds(direct_end, 20000.0, LIGHT_SPEED_MPS * 0.12),
		"tradeoff": (
			"Fastest closure into <=7.0 lm Anvil Station ToT strike range; exposes FORE throat."
			if is_operation_starfall()
			else "Fastest closure (meets CLOSE TO ENGAGE); exposes FORE throat during burn."
		),
		"selected": intercept_course == InterceptCourse.FLANK_INTERCEPT
	})

	# OPT 2 (North Arc / Cyan): Oblique Broadside Intercept — cuts off FLANK NORTH while keeping sidewall angled
	var broadside_mid_1: Vector2 = target_lm * 0.32 + perp * 2.1
	var broadside_mid_2: Vector2 = target_lm * 0.68 + perp * 1.9
	var broadside_end: Vector2 = target_lm + perp * 1.3
	var broadside_pts: Array[Vector2] = [
		Vector2.ZERO,
		broadside_mid_1,
		broadside_mid_2,
		broadside_end
	]
	options.append({
		"course": InterceptCourse.BROADSIDE_CLOSURE,
		"id": "BROADSIDE_CLOSURE",
		"short_label": "OPT 1: NORTH STEALTH" if is_operation_starfall() else "OPT 1: NORTH BROADSIDE",
		"title": "NORTH STEALTH APPROACH (ANVIL STATION)" if is_operation_starfall() else "NORTH OBLIQUE BROADSIDE INTERCEPT",
		"waypoints_lm": broadside_pts,
		"intercept_point_lm": broadside_end,
		"eta_seconds": _estimate_intercept_eta_seconds(broadside_end, 12000.0, LIGHT_SPEED_MPS * 0.08),
		"tradeoff": (
			"Stealth arc around VHN Picket Destroyers into 7.0 lm Anvil ToT range; keeps sidewalls angled (+10% PD)."
			if is_operation_starfall()
			else "Matches FLANK NORTH; keeps Sidewall angled & broadsides unmasked (+10% PD)."
		),
		"selected": intercept_course == InterceptCourse.BROADSIDE_CLOSURE
	})

	# OPT 3 (South Arc / Blue): South Flank & Stand-Off Intercept — cuts off FLANK / DISENGAGE & bleeds enemy missiles
	var south_mid_1: Vector2 = target_lm * 0.28 - perp * 2.0
	var south_mid_2: Vector2 = target_lm * 0.56 - perp * 2.2
	var hold_end: Vector2 = target_lm * 0.80 - perp * 1.6
	var hold_pts: Array[Vector2] = [
		Vector2.ZERO,
		south_mid_1,
		south_mid_2,
		hold_end
	]
	options.append({
		"course": InterceptCourse.HOLD_COURSE,
		"id": "HOLD_COURSE",
		"short_label": "OPT 3: SOUTH STAND-OFF",
		"title": "SOUTH FLANK / STAND-OFF INTERCEPT",
		"waypoints_lm": hold_pts,
		"intercept_point_lm": hold_end,
		"eta_seconds": _estimate_intercept_eta_seconds(hold_end, 6000.0, LIGHT_SPEED_MPS * 0.04),
		"tradeoff": "Matches FLANK / DISENGAGE; opens lateral angle to bleed enemy missile fuel.",
		"selected": intercept_course == InterceptCourse.HOLD_COURSE
	})
	return options


func _estimate_intercept_eta_seconds(
	target_rel_lm: Vector2,
	max_accel_mps2: float,
	max_speed_mps: float
) -> float:
	var dist_m: float = target_rel_lm.length() * LIGHT_MINUTE_M
	if dist_m <= 0.15 * LIGHT_MINUTE_M:
		return 0.0
	var flagship: Dictionary = _simulation.get_entity_state("warspite")
	var dir: Vector2 = target_rel_lm.normalized()
	var v_close: float = maxf(
		0.0,
		flagship["velocity"][0] * dir.x + flagship["velocity"][1] * dir.y
	)
	var accel_time: float = maxf(0.0, (max_speed_mps - v_close) / maxf(max_accel_mps2, 1.0))
	var accel_dist: float = v_close * accel_time + 0.5 * max_accel_mps2 * accel_time * accel_time
	if dist_m <= accel_dist:
		return maxf(0.0, (-v_close + sqrt(v_close * v_close + 2.0 * max_accel_mps2 * dist_m)) / maxf(max_accel_mps2, 1.0))
	return accel_time + (dist_m - accel_dist) / maxf(max_speed_mps, 1.0)


func get_enemy_probable_courses(contact_id: String) -> Array[Dictionary]:
	# Computes the enemy's probable courses during the light-speed signal delay window
	# (handles both stationary ambush contacts like Mission 01 and already-moving contacts for future missions!)
	var flagship: Dictionary = _simulation.get_entity_state("warspite")
	var entity_id: String = "cruisers" if contact_id == "cruisers" else "forward_wing"
	if entity_id == "cruisers" and (
		_simulation.sim_time_seconds < mission_data.cruiser_report_time_seconds - ORDER_TIME_EPSILON
		or are_cruisers_neutralized()
	):
		return []
	if entity_id == "forward_wing" and (
		_simulation.sim_time_seconds < mission_data.destroyer_report_time_seconds - ORDER_TIME_EPSILON
		or forward_wing_defeated
	):
		return []

	var target_state: Dictionary = _simulation.get_entity_state(entity_id)
	var origin_lm: Vector2 = _relative_light_minutes(target_state["position"], flagship["position"])
	var vel_lm_s: Vector2 = Vector2(target_state["velocity"][0], target_state["velocity"][1]) / LIGHT_MINUTE_M
	var delay_s: float = maxf(120.0, origin_lm.length() * 60.0)
	var speed_c: float = (vel_lm_s.length() * LIGHT_MINUTE_M) / LIGHT_SPEED_MPS
	var courses: Array[Dictionary] = []

	if speed_c > 0.002:
		# Enemy is already traveling on a course -> extrapolate straight + port/starboard evasive turns
		var fwd_dir: Vector2 = vel_lm_s.normalized()
		var travel_lm: float = clampf(vel_lm_s.length() * delay_s * 1.4, 0.8, 3.2)
		courses.append({
			"label": "MAINTAIN COURSE",
			"points_lm": [origin_lm, origin_lm + fwd_dir * (travel_lm * 0.5), origin_lm + fwd_dir * travel_lm]
		})
		var port_dir: Vector2 = fwd_dir.rotated(deg_to_rad(28.0))
		courses.append({
			"label": "PORT TURN",
			"points_lm": [origin_lm, origin_lm + fwd_dir * (travel_lm * 0.35) + port_dir * (travel_lm * 0.25), origin_lm + port_dir * travel_lm]
		})
		var stbd_dir: Vector2 = fwd_dir.rotated(deg_to_rad(-28.0))
		courses.append({
			"label": "STBD TURN",
			"points_lm": [origin_lm, origin_lm + fwd_dir * (travel_lm * 0.35) + stbd_dir * (travel_lm * 0.25), origin_lm + stbd_dir * travel_lm]
		})
	else:
		# Enemy stayed hidden/stationary in ambush -> show likely maneuvers during the light-delay gap
		var to_tg: Vector2 = (-origin_lm).normalized() if origin_lm.length_squared() > 0.01 else Vector2.LEFT
		var perp: Vector2 = Vector2(-to_tg.y, to_tg.x)
		var reach_lm: float = clampf((delay_s / 480.0) * 1.65, 0.55, 2.1)
		courses.append({
			"label": "CLOSE TO ENGAGE",
			"points_lm": [origin_lm, origin_lm + to_tg * (reach_lm * 0.5), origin_lm + to_tg * reach_lm]
		})
		courses.append({
			"label": "FLANK NORTH",
			"points_lm": [origin_lm, origin_lm + (to_tg * 0.4 + perp * 0.6) * (reach_lm * 0.55), origin_lm + (to_tg * 0.35 + perp * 0.9) * reach_lm]
		})
		courses.append({
			"label": "FLANK / DISENGAGE",
			"points_lm": [origin_lm, origin_lm + (-to_tg * 0.45 - perp * 0.55) * (reach_lm * 0.55), origin_lm + (-to_tg * 0.65 - perp * 0.75) * reach_lm]
		})
	return courses


func _update_intercept_events() -> void:
	if (
		intercept_order_state == InterceptOrderState.TRANSMITTING
		and _simulation.sim_time_seconds
		>= _intercept_order_delivery_time - ORDER_TIME_EPSILON
	):
		intercept_course = _pending_intercept_course
		intercept_order_state = InterceptOrderState.ACTIVE
		_intercept_activation_time = _simulation.sim_time_seconds
		bearing_driven_aspect = false
		_has_custom_waypoint = false
		_lock_active_intercept_waypoints(intercept_course)
		if intercept_course == InterceptCourse.FLANK_INTERCEPT:
			presented_aspect = PresentedAspect.FORE
			cruisers_intercept_engaged = true
		elif intercept_course == InterceptCourse.BROADSIDE_CLOSURE:
			if presented_aspect == PresentedAspect.FORE or presented_aspect == PresentedAspect.AFT:
				presented_aspect = PresentedAspect.PORT
			cruisers_intercept_engaged = true
		elif intercept_course == InterceptCourse.HYPER_OUT:
			presented_aspect = PresentedAspect.AFT
		elif intercept_course == InterceptCourse.ORBIT_CALEDON:
			presented_aspect = PresentedAspect.FORE
		var ws_accel: PackedFloat64Array = _flagship_intercept_acceleration()
		if reactor_overdrive_active:
			ws_accel = _vector(ws_accel[0] * 1.25, ws_accel[1] * 1.25)
		_simulation.set_entity_acceleration("warspite", ws_accel)

	if (
		mission_outcome == MissionOutcome.IN_PROGRESS
		and intercept_order_state == InterceptOrderState.ACTIVE
		and intercept_course == InterceptCourse.ORBIT_CALEDON
	):
		var flagship_o: Dictionary = _simulation.get_entity_state("warspite")
		var dx_o: float = 10.0 * LIGHT_MINUTE_M - flagship_o["position"][0]
		var dy_o: float = -flagship_o["position"][1]
		if sqrt(dx_o * dx_o + dy_o * dy_o) <= CALEDON_ORBIT_RADIUS_LM * LIGHT_MINUTE_M:
			caledon_orbit_achieved = true
			if are_cruisers_neutralized():
				mission_outcome = MissionOutcome.VICTORY
				last_defense_outcome = "CALEDON_ORBIT_DELIVERED"

	if (
		mission_outcome == MissionOutcome.IN_PROGRESS
		and intercept_order_state == InterceptOrderState.ACTIVE
		and intercept_course == InterceptCourse.HYPER_OUT
	):
		hyper_out_contested = _evaluate_hyper_out_contested()
		var flagship: Dictionary = _simulation.get_entity_state("warspite")
		if flagship["position"][0] <= HYPER_LIMIT_X_LM * LIGHT_MINUTE_M:
			hyper_limit_reached = true
			if is_operation_starfall() and anvil_station_destroyed:
				mission_outcome = MissionOutcome.VICTORY
				last_defense_outcome = "STARFALL_DECISIVE_VICTORY"
			else:
				mission_outcome = MissionOutcome.ESCAPED
				last_defense_outcome = "HYPER_ESCAPED"
			enemy_ai_state = EnemyAIState.RETREATING


func _lock_active_intercept_waypoints(course: int) -> void:
	_active_intercept_waypoints_m.clear()
	_active_intercept_waypoint_index = 0
	var flagship: Dictionary = _simulation.get_entity_state("warspite")
	var options: Array[Dictionary] = get_intercept_options()
	for opt in options:
		if opt["course"] == course:
			var pts: Array = opt["waypoints_lm"]
			for i in range(1, pts.size()):
				var rel_lm: Vector2 = pts[i]
				_active_intercept_waypoints_m.append(_vector(
					flagship["position"][0] + rel_lm.x * LIGHT_MINUTE_M,
					flagship["position"][1] + rel_lm.y * LIGHT_MINUTE_M
				))
			return


func _flagship_intercept_acceleration() -> PackedFloat64Array:
	if intercept_order_state != InterceptOrderState.ACTIVE:
		return _vector(0.0, 0.0)
	var flagship: Dictionary = _simulation.get_entity_state("warspite")
	if intercept_course == InterceptCourse.HYPER_OUT:
		if -flagship["velocity"][0] >= HYPER_BURN_MAX_SPEED_MPS:
			return _vector(0.0, 0.0)
		return _vector(-HYPER_BURN_ACCELERATION_MPS2, 0.0)

	if intercept_course == InterceptCourse.ORBIT_CALEDON:
		var dx_p: float = 10.0 * LIGHT_MINUTE_M - flagship["position"][0]
		var dy_p: float = -flagship["position"][1]
		var dist_p: float = sqrt(dx_p * dx_p + dy_p * dy_p)
		if dist_p <= CALEDON_ORBIT_RADIUS_LM * LIGHT_MINUTE_M:
			return _vector(0.0, 0.0)
		# Velocity-matching steering: kills any leftover enemy-pursuit velocity and curves cleanly onto Caledon Prime!
		var des_speed_p: float = minf(
			HYPER_BURN_MAX_SPEED_MPS,
			maxf(HYPER_BURN_MAX_SPEED_MPS * 0.25, sqrt(2.0 * HYPER_BURN_ACCELERATION_MPS2 * dist_p))
		)
		var dvx_p: float = (dx_p / dist_p) * des_speed_p - flagship["velocity"][0]
		var dvy_p: float = (dy_p / dist_p) * des_speed_p - flagship["velocity"][1]
		var dv_len: float = sqrt(dvx_p * dvx_p + dvy_p * dvy_p)
		if dv_len <= 1.0:
			return _vector(0.0, 0.0)
		return _vector(
			dvx_p / dv_len * HYPER_BURN_ACCELERATION_MPS2,
			dvy_p / dv_len * HYPER_BURN_ACCELERATION_MPS2
		)

	if intercept_course == InterceptCourse.TURNOVER_BRAKE:
		var vx_b: float = flagship["velocity"][0]
		var vy_b: float = flagship["velocity"][1]
		var spd_b: float = sqrt(vx_b * vx_b + vy_b * vy_b)
		if spd_b < 50.0:
			return _vector(0.0, 0.0)
		var brake_a: float = 20000.0 * clampf(flagship_throttle, 0.25, 1.0)
		return _vector(-vx_b / spd_b * brake_a, -vy_b / spd_b * brake_a)

	if intercept_course == InterceptCourse.CUSTOM_WAYPOINT:
		if flagship_throttle <= 0.01 or not _has_custom_waypoint:
			return _vector(0.0, 0.0)
		var max_a_c: float = 20000.0 * clampf(flagship_throttle, 0.0, 1.0)
		var max_s_c: float = LIGHT_SPEED_MPS * 0.12
		var to_cw: PackedFloat64Array = _vector(
			_custom_waypoint_m[0] - flagship["position"][0],
			_custom_waypoint_m[1] - flagship["position"][1]
		)
		var d_cw: float = _vector_length(to_cw)
		if d_cw <= 0.12 * LIGHT_MINUTE_M:
			return _vector(0.0, 0.0)
		var des_s: float = minf(max_s_c, sqrt(2.0 * max_a_c * d_cw))
		var des_vx: float = to_cw[0] / d_cw * des_s
		var des_vy: float = to_cw[1] / d_cw * des_s
		var steer_t: float = 18.0
		var cax: float = (des_vx - flagship["velocity"][0]) / steer_t
		var cay: float = (des_vy - flagship["velocity"][1]) / steer_t
		var cam: float = sqrt(cax * cax + cay * cay)
		if cam > max_a_c:
			cax = cax / cam * max_a_c
			cay = cay / cam * max_a_c
		return _vector(cax, cay)

	var max_accel: float = 12000.0
	var max_speed: float = LIGHT_SPEED_MPS * 0.08
	match intercept_course:
		InterceptCourse.FLANK_INTERCEPT:
			max_accel = 20000.0
			max_speed = LIGHT_SPEED_MPS * 0.12
		InterceptCourse.BROADSIDE_CLOSURE:
			max_accel = 12000.0
			max_speed = LIGHT_SPEED_MPS * 0.08
		InterceptCourse.HOLD_COURSE:
			max_accel = 6000.0
			max_speed = LIGHT_SPEED_MPS * 0.04

	if _active_intercept_waypoints_m.is_empty():
		var cruisers: Dictionary = _simulation.get_entity_state("cruisers")
		var to_cruisers: PackedFloat64Array = _vector(
			cruisers["position"][0] - flagship["position"][0],
			cruisers["position"][1] - flagship["position"][1]
		)
		var dist_c: float = _vector_length(to_cruisers)
		if dist_c <= 1.0:
			return _vector(0.0, 0.0)
		return _vector(to_cruisers[0] / dist_c * max_accel, to_cruisers[1] / dist_c * max_accel)

	# Advance to next waypoint along the plotted curve when within 0.25 lm
	var switch_radius_m: float = 0.25 * LIGHT_MINUTE_M
	while _active_intercept_waypoint_index < _active_intercept_waypoints_m.size() - 1:
		var wp_check: PackedFloat64Array = _active_intercept_waypoints_m[_active_intercept_waypoint_index]
		var err_check: PackedFloat64Array = _vector(
			wp_check[0] - flagship["position"][0],
			wp_check[1] - flagship["position"][1]
		)
		if _vector_length(err_check) <= switch_radius_m:
			_active_intercept_waypoint_index += 1
		else:
			break

	var target_wp: PackedFloat64Array = _active_intercept_waypoints_m[_active_intercept_waypoint_index]
	var to_wp: PackedFloat64Array = _vector(
		target_wp[0] - flagship["position"][0],
		target_wp[1] - flagship["position"][1]
	)
	var dist: float = _vector_length(to_wp)
	# If we reached the final locked waypoint (e.g. from an earlier destroyer intercept) but living cruisers are still > 1.35 lm away,
	# automatically re-lock the intercept curve onto the live cruisers so the ship never stalls in empty space!
	if (
		_active_intercept_waypoint_index == _active_intercept_waypoints_m.size() - 1
		and dist <= 0.30 * LIGHT_MINUTE_M
		and can_plot_cruiser_intercept()
		and not are_cruisers_neutralized()
		and get_cruiser_live_range_lm() > 1.35
	):
		_lock_active_intercept_waypoints(intercept_course)
		if not _active_intercept_waypoints_m.is_empty():
			target_wp = _active_intercept_waypoints_m[0]
			to_wp = _vector(
				target_wp[0] - flagship["position"][0],
				target_wp[1] - flagship["position"][1]
			)
			dist = _vector_length(to_wp)
	if dist <= SCREEN_POSITION_TOLERANCE_M:
		return _vector(0.0, 0.0)

	# Steer velocity smoothly toward the waypoint tangent so the ship bends along the curve
	var desired_speed: float = minf(max_speed, sqrt(2.0 * max_accel * dist))
	var desired_vx: float = to_wp[0] / dist * desired_speed
	var desired_vy: float = to_wp[1] / dist * desired_speed
	var steering_time: float = 20.0
	var ax: float = (desired_vx - flagship["velocity"][0]) / steering_time
	var ay: float = (desired_vy - flagship["velocity"][1]) / steering_time
	var a_mag: float = sqrt(ax * ax + ay * ay)
	if a_mag > max_accel:
		var scale: float = max_accel / a_mag
		ax *= scale
		ay *= scale
	return _vector(ax, ay)


func get_point_defense_probability() -> float:
	var probability: float = mission_data.flagship_data.base_pd_probability
	if is_escort_screen_formation_established():
		probability += mission_data.flagship_data.screen_pd_bonus
	if (
		intercept_order_state == InterceptOrderState.ACTIVE
		and intercept_course == InterceptCourse.BROADSIDE_CLOSURE
	):
		probability += 0.10
	if ew_decoy_active_remaining > 0.0:
		probability += 0.25
	return clampf(probability, 0.0, 0.96)


func get_effective_order_resolution_seconds() -> float:
	return mission_data.order_resolution_seconds * (1.0 + (crew_stress / 100.0) * 0.65)


func can_order_crew_composure() -> bool:
	return (
		mission_outcome == MissionOutcome.IN_PROGRESS
		and crew_stress >= 15.0
		and composure_cooldown_seconds <= ORDER_TIME_EPSILON
	)


func order_crew_composure() -> bool:
	if not can_order_crew_composure():
		return false
	crew_stress = maxf(0.0, crew_stress - 32.0)
	composure_cooldown_seconds = 75.0
	return true


func can_deploy_ew_decoy() -> bool:
	return (
		mission_outcome == MissionOutcome.IN_PROGRESS
		and ew_decoy_charges > 0
		and ew_decoy_active_remaining <= ORDER_TIME_EPSILON
		and ew_decoy_cooldown_seconds <= ORDER_TIME_EPSILON
	)


func deploy_ew_decoy() -> bool:
	if not can_deploy_ew_decoy():
		return false
	ew_decoy_charges -= 1
	ew_decoy_active_remaining = 45.0
	ew_decoy_cooldown_seconds = 60.0
	if is_operation_starfall() and not tarsis_alarm_triggered and not picket_spoofed_by_decoy:
		picket_spoofed_by_decoy = true
		add_cic_log("EW", "RANS SPECTRE Ghost Decoy Drone drawing VHN Picket Destroyers off-axis — stealth window extended!", "INFO")
	return true


func set_dc_priority(target: String) -> void:
	if target in ["hull", "port_sw", "stbd_sw", "reactor", "fire_control"]:
		dc_priority = target


func get_subsystem_summary() -> Dictionary:
	return {
		"port_sw": subsys_port_sw_hp,
		"stbd_sw": subsys_stbd_sw_hp,
		"reactor": subsys_reactor_hp,
		"fire_control": subsys_fire_control_hp,
		"dc_priority": dc_priority
	}


func add_cic_log(station: String, message: String, level: String = "INFO", time_override: float = -1.0) -> void:
	cic_log.append({
		"time_str": _format_duration(time_override if time_override >= 0.0 else _simulation.sim_time_seconds),
		"station": station,
		"message": message,
		"level": level
	})
	if cic_log.size() > 60:
		cic_log.pop_front()


func get_nearest_inbound_impact_seconds() -> float:
	var best: float = INF
	for msl in get_reported_inbound_enemy_missiles():
		var rem: float = float(msl.get("impact_time", 0.0)) - _simulation.sim_time_seconds
		if rem > 0.0 and rem < best:
			best = rem
	return -1.0 if best == INF else best


func get_mission_outcome_name() -> String:
	match mission_outcome:
		MissionOutcome.VICTORY:
			return "VICTORY"
		MissionOutcome.DEFEAT:
			return "DEFEAT"
		MissionOutcome.ESCAPED:
			return "ESCAPED"
	return "IN_PROGRESS"


func can_dispatch_marines() -> bool:
	return (
		mission_outcome == MissionOutcome.IN_PROGRESS
		and cruiser_group_state == CruiserGroupState.SURRENDERED
		and (boarding_state == BoardingState.NOT_AVAILABLE or boarding_state == BoardingState.READY)
	)


func dispatch_marine_boarding() -> bool:
	if not can_dispatch_marines():
		return false
	boarding_state = BoardingState.SHUTTLE_LAUNCHED
	_boarding_start_time = _simulation.sim_time_seconds
	return true


func get_boarding_status_name() -> String:
	match boarding_state:
		BoardingState.READY:
			return "READY"
		BoardingState.SHUTTLE_LAUNCHED:
			return "SHUTTLE_LAUNCHED"
		BoardingState.DOCKING:
			return "DOCKING"
		BoardingState.SECURING_SHIP:
			return "SECURING_SHIP"
		BoardingState.COMPLETED:
			return "COMPLETED"
	return "NOT_AVAILABLE"


func get_boarding_progress() -> float:
	if boarding_state == BoardingState.COMPLETED:
		return 1.0
	if _boarding_start_time < 0.0:
		return 0.0
	return clampf((_simulation.sim_time_seconds - _boarding_start_time) / 110.0, 0.0, 1.0)


func get_boarding_status_text() -> String:
	match boarding_state:
		BoardingState.READY:
			return "HOSTILE CRUISER SURRENDERED — MARINE BOARDING SHUTTLE READY"
		BoardingState.SHUTTLE_LAUNCHED:
			return "RANS TALON-1 LAUNCHED — BURNING FOR SURRENDERED CRUISER"
		BoardingState.DOCKING:
			return "RANS TALON-1 MATCHING ROTATION — DOCKING AT DORSAL AIRLOCK"
		BoardingState.SECURING_SHIP:
			return "REPUBLIC MARINES ABOARD — SECURING CIC & EXTRACTING NAV-CORES"
		BoardingState.COMPLETED:
			return "INTEL CAPTURED: THE VAELOR HEGEMONY (+10% FACTION EW BONUS · NEW STORY BRANCH)"
	if cruiser_group_state == CruiserGroupState.DESTROYED:
		return "NO INTACT ENEMY HULLS REMAINING TO BOARD"
	if cruiser_group_state == CruiserGroupState.HYPERED_OUT:
		return "HOSTILE CRUISERS HYPERED OUT — NO TARGETS TO BOARD"
	return "AWAITING ENEMY SURRENDER TO DISPATCH MARINE BOARDING TEAM"


func set_flagship_throttle(throttle: float) -> void:
	flagship_throttle = clampf(throttle, 0.0, 1.0)


func plot_custom_waypoint_lm(relative_target_lm: Vector2, throttle: float = -1.0) -> bool:
	if mission_outcome != MissionOutcome.IN_PROGRESS:
		return false
	if throttle >= 0.0:
		flagship_throttle = clampf(throttle, 0.0, 1.0)
	elif flagship_throttle < 0.05:
		flagship_throttle = 0.75
	var flagship: Dictionary = _simulation.get_entity_state("warspite")
	_custom_waypoint_m = _vector(
		flagship["position"][0] + relative_target_lm.x * LIGHT_MINUTE_M,
		flagship["position"][1] + relative_target_lm.y * LIGHT_MINUTE_M
	)
	_has_custom_waypoint = true
	intercept_course = InterceptCourse.CUSTOM_WAYPOINT
	intercept_order_state = InterceptOrderState.ACTIVE
	bearing_driven_aspect = true
	return true


func get_flagship_speed_c() -> float:
	var flagship: Dictionary = _simulation.get_entity_state("warspite")
	return _vector_length(flagship["velocity"]) / LIGHT_SPEED_MPS


func order_turnover_brake() -> bool:
	if mission_outcome != MissionOutcome.IN_PROGRESS:
		return false
	var flagship: Dictionary = _simulation.get_entity_state("warspite")
	if _vector_length(flagship["velocity"]) < 50.0:
		return false
	intercept_course = InterceptCourse.TURNOVER_BRAKE
	intercept_order_state = InterceptOrderState.ACTIVE
	_has_custom_waypoint = false
	bearing_driven_aspect = true
	if flagship_throttle < 0.25:
		flagship_throttle = 1.0
	return true


func order_roll_ship() -> bool:
	if mission_outcome != MissionOutcome.IN_PROGRESS or flagship_rolling:
		return false
	flagship_rolling = true
	_roll_complete_time = _simulation.sim_time_seconds + 30.0
	bearing_driven_aspect = true
	return true


func get_relative_bearing_to_cruisers_deg() -> float:
	var flagship: Dictionary = _simulation.get_entity_state("warspite")
	var cruisers: Dictionary = _simulation.get_entity_state("cruisers")
	var rel: Vector2 = _relative_light_minutes(cruisers["position"], flagship["position"])
	if rel.length_squared() < 1.0e-8:
		return 90.0
	var threat_angle: float = atan2(rel.y, rel.x)
	var diff: float = wrapf(threat_angle - flagship_heading_rad, -PI, PI)
	return rad_to_deg(diff)


func is_broadside_bearing_on_cruisers() -> bool:
	var abs_deg: float = absf(get_relative_bearing_to_cruisers_deg())
	return abs_deg >= 32.0 and abs_deg <= 148.0


func get_heading_bearing_status_text() -> String:
	var rel_deg: float = get_relative_bearing_to_cruisers_deg()
	var abs_deg: float = absf(rel_deg)
	var aspect_str: String = get_presented_aspect_name()
	if flagship_rolling:
		var rem: float = maxf(0.0, _roll_complete_time - _simulation.sim_time_seconds)
		return "ROLLING SHIP 180° (%s)  ·  BEARING %.0f°" % [_format_duration(rem), abs_deg]
	if abs_deg < 32.0:
		return "BEARING %.0f° FORE — BOW THROAT EXPOSED (NO BROADSIDE)" % abs_deg
	if abs_deg > 148.0:
		return "BEARING %.0f° AFT — STERN THROAT EXPOSED (NO BROADSIDE)" % abs_deg
	return "BEARING %.0f° %s — SIDEWALL & BROADSIDE UNMASKED" % [abs_deg, aspect_str]


func preview_custom_trajectory_lm(relative_target_lm: Vector2, throttle: float = -1.0) -> Dictionary:
	var th: float = flagship_throttle if throttle < 0.0 else clampf(throttle, 0.0, 1.0)
	if th < 0.05:
		th = 0.75
	var flagship: Dictionary = _simulation.get_entity_state("warspite")
	var cruisers: Dictionary = _simulation.get_entity_state("cruisers")
	var pos: Vector2 = Vector2.ZERO
	var vel: Vector2 = Vector2(flagship["velocity"][0], flagship["velocity"][1]) / LIGHT_MINUTE_M
	var c_pos: Vector2 = _relative_light_minutes(cruisers["position"], flagship["position"])
	var c_vel: Vector2 = Vector2(cruisers["velocity"][0], cruisers["velocity"][1]) / LIGHT_MINUTE_M
	var max_a_lm: float = (20000.0 * th) / LIGHT_MINUTE_M
	var max_s_lm: float = (LIGHT_SPEED_MPS * 0.12) / LIGHT_MINUTE_M
	var pts: Array[Vector2] = [Vector2.ZERO]
	var dt: float = 30.0
	var min_cpa: float = pos.distance_to(c_pos)
	var cpa_t: float = 0.0
	var eta: float = 0.0
	for step in range(1, 25):
		var to_wp: Vector2 = relative_target_lm - pos
		var dist: float = to_wp.length()
		if dist <= 0.18:
			eta = float(step) * dt
			pts.append(relative_target_lm)
			break
		var des_s: float = minf(max_s_lm, sqrt(2.0 * max_a_lm * dist))
		var des_v: Vector2 = to_wp / dist * des_s
		var acc: Vector2 = (des_v - vel) / 18.0
		if acc.length() > max_a_lm:
			acc = acc.normalized() * max_a_lm
		pos += vel * dt + 0.5 * acc * dt * dt
		vel += acc * dt
		c_pos += c_vel * dt
		var d_c: float = pos.distance_to(c_pos)
		if d_c < min_cpa:
			min_cpa = d_c
			cpa_t = float(step) * dt
		if step % 2 == 0:
			pts.append(pos)
		eta = float(step) * dt
	return {
		"waypoints_lm": pts,
		"eta_seconds": eta,
		"cpa_lm": min_cpa,
		"cpa_time_seconds": cpa_t,
		"final_speed_c": (vel.length() * LIGHT_MINUTE_M) / LIGHT_SPEED_MPS
	}


func _update_flagship_heading_and_aspect(dt: float) -> void:
	var flagship: Dictionary = _simulation.get_entity_state("warspite")
	var ax: float = flagship["acceleration"][0]
	var ay: float = flagship["acceleration"][1]
	var vx: float = flagship["velocity"][0]
	var vy: float = flagship["velocity"][1]
	var desired_heading: float = flagship_heading_rad
	if ax * ax + ay * ay > 100.0:
		desired_heading = atan2(ay, ax)
	elif vx * vx + vy * vy > 100.0:
		desired_heading = atan2(vy, vx)
	var diff: float = wrapf(desired_heading - flagship_heading_rad, -PI, PI)
	var max_turn: float = 0.055 * dt
	flagship_heading_rad = wrapf(flagship_heading_rad + clampf(diff, -max_turn, max_turn), -PI, PI)

	if flagship_rolling and _simulation.sim_time_seconds >= _roll_complete_time - ORDER_TIME_EPSILON:
		flagship_rolling = false
		flagship_roll_inverted = not flagship_roll_inverted

	if bearing_driven_aspect:
		var rel_deg: float = get_relative_bearing_to_cruisers_deg()
		var abs_deg: float = absf(rel_deg)
		if abs_deg < 32.0:
			presented_aspect = PresentedAspect.FORE
		elif abs_deg > 148.0:
			presented_aspect = PresentedAspect.AFT
		else:
			var port_facing: bool = rel_deg > 0.0
			if flagship_roll_inverted:
				port_facing = not port_facing
			presented_aspect = PresentedAspect.PORT if port_facing else PresentedAspect.STARBOARD


func get_engineering_summary() -> Dictionary:
	return {
		"reactor_heat": warspite_reactor_heat,
		"overdrive_active": reactor_overdrive_active,
		"overdrive_overheated": reactor_overheated_tripped,
		"damage_control_active": damage_control_active,
		"sidewall_boost_active": sidewall_boost_remaining_seconds > 0.0,
		"sidewall_boost_remaining": sidewall_boost_remaining_seconds,
		"sidewall_boost_cooldown": sidewall_boost_cooldown_seconds,
		"can_sidewall_boost": can_order_sidewall_boost(),
		"can_damage_control": can_toggle_damage_control(),
		"can_toggle_overdrive": can_toggle_reactor_overdrive()
	}


func can_order_sidewall_boost() -> bool:
	if mission_outcome != MissionOutcome.IN_PROGRESS or alert_state != AlertState.BATTLE_STATIONS:
		return false
	if sidewall_boost_remaining_seconds > 0.0 or sidewall_boost_cooldown_seconds > 0.0:
		return false
	if warspite_reactor_heat > 72.0:
		return false
	var max_sw: float = WARSPITE_MAX_SIDEWALL_HP
	return warspite_port_sidewall_hp < max_sw - 0.5 or warspite_starboard_sidewall_hp < max_sw - 0.5


func order_sidewall_boost() -> bool:
	if not can_order_sidewall_boost():
		return false
	sidewall_boost_remaining_seconds = 30.0
	sidewall_boost_cooldown_seconds = 90.0
	warspite_reactor_heat = clampf(warspite_reactor_heat + 26.0, 0.0, 100.0)
	return true


func can_toggle_damage_control() -> bool:
	if mission_outcome != MissionOutcome.IN_PROGRESS:
		return false
	if damage_control_active:
		return true
	var any_subsys_damaged: bool = (
		subsys_port_sw_hp < 99.5
		or subsys_stbd_sw_hp < 99.5
		or subsys_reactor_hp < 99.5
		or subsys_fire_control_hp < 99.5
	)
	return (warspite_hull_hp > 0.0 and warspite_hull_hp < 85.0) or any_subsys_damaged


func toggle_damage_control() -> bool:
	if not can_toggle_damage_control():
		return false
	damage_control_active = not damage_control_active
	return true


func can_toggle_reactor_overdrive() -> bool:
	if mission_outcome != MissionOutcome.IN_PROGRESS:
		return false
	if reactor_overdrive_active:
		return true
	if alert_state != AlertState.BATTLE_STATIONS or reactor_overheated_tripped:
		return false
	return warspite_reactor_heat < 85.0


func toggle_reactor_overdrive() -> bool:
	if not can_toggle_reactor_overdrive():
		return false
	reactor_overdrive_active = not reactor_overdrive_active
	return true


func _update_engineering_systems(dt: float) -> void:
	if mission_outcome != MissionOutcome.IN_PROGRESS:
		reactor_overdrive_active = false
		damage_control_active = false
		sidewall_boost_remaining_seconds = 0.0
		return

	if sidewall_boost_cooldown_seconds > 0.0:
		sidewall_boost_cooldown_seconds = maxf(0.0, sidewall_boost_cooldown_seconds - dt)
	if composure_cooldown_seconds > 0.0:
		composure_cooldown_seconds = maxf(0.0, composure_cooldown_seconds - dt)
	if ew_decoy_active_remaining > 0.0:
		ew_decoy_active_remaining = maxf(0.0, ew_decoy_active_remaining - dt)
	if ew_decoy_cooldown_seconds > 0.0:
		ew_decoy_cooldown_seconds = maxf(0.0, ew_decoy_cooldown_seconds - dt)

	# Natural crew stress recovery
	var under_fire: bool = not get_reported_inbound_enemy_missiles().is_empty()
	crew_stress = maxf(0.0, crew_stress - (0.06 if under_fire else 0.24) * dt)

	var max_sw: float = WARSPITE_MAX_SIDEWALL_HP
	if sidewall_boost_remaining_seconds > 0.0:
		sidewall_boost_remaining_seconds = maxf(0.0, sidewall_boost_remaining_seconds - dt)
		var recharge: float = 1.25 * dt
		if presented_aspect == PresentedAspect.PORT and warspite_port_sidewall_hp < max_sw:
			warspite_port_sidewall_hp = minf(max_sw, warspite_port_sidewall_hp + recharge)
		elif presented_aspect == PresentedAspect.STARBOARD and warspite_starboard_sidewall_hp < max_sw:
			warspite_starboard_sidewall_hp = minf(max_sw, warspite_starboard_sidewall_hp + recharge)
		elif warspite_port_sidewall_hp <= warspite_starboard_sidewall_hp:
			warspite_port_sidewall_hp = minf(max_sw, warspite_port_sidewall_hp + recharge)
		else:
			warspite_starboard_sidewall_hp = minf(max_sw, warspite_starboard_sidewall_hp + recharge)

	if damage_control_active:
		var repaired_any: bool = false
		if dc_priority == "port_sw" and subsys_port_sw_hp < 100.0:
			subsys_port_sw_hp = minf(100.0, subsys_port_sw_hp + 1.35 * dt)
			repaired_any = true
			if subsys_port_sw_hp >= 100.0:
				last_repaired_subsystem = "PORT SIDEWALL EMITTER"
		elif dc_priority == "stbd_sw" and subsys_stbd_sw_hp < 100.0:
			subsys_stbd_sw_hp = minf(100.0, subsys_stbd_sw_hp + 1.35 * dt)
			repaired_any = true
			if subsys_stbd_sw_hp >= 100.0:
				last_repaired_subsystem = "STARBOARD SIDEWALL EMITTER"
		elif dc_priority == "reactor" and subsys_reactor_hp < 100.0:
			subsys_reactor_hp = minf(100.0, subsys_reactor_hp + 1.35 * dt)
			repaired_any = true
			if subsys_reactor_hp >= 100.0:
				last_repaired_subsystem = "MAIN REACTOR"
		elif dc_priority == "fire_control" and subsys_fire_control_hp < 100.0:
			subsys_fire_control_hp = minf(100.0, subsys_fire_control_hp + 1.35 * dt)
			repaired_any = true
			if subsys_fire_control_hp >= 100.0:
				last_repaired_subsystem = "FIRE-CONTROL ARRAY"
		elif warspite_hull_hp > 0.0 and warspite_hull_hp < 85.0:
			warspite_hull_hp = minf(85.0, warspite_hull_hp + 0.38 * dt)
			repaired_any = true
		if repaired_any:
			warspite_reactor_heat = clampf(warspite_reactor_heat + 0.06 * dt, 0.0, 100.0)
		else:
			damage_control_active = false

	var cooling_factor: float = clampf(subsys_reactor_hp / 100.0, 0.35, 1.0)
	if reactor_overdrive_active:
		warspite_reactor_heat = clampf(warspite_reactor_heat + (0.42 / cooling_factor) * dt, 0.0, 100.0)
		if warspite_reactor_heat >= 95.0:
			reactor_overdrive_active = false
			reactor_overheated_tripped = true
			crew_stress = clampf(crew_stress + 15.0, 0.0, 100.0)
	else:
		warspite_reactor_heat = maxf(0.0, warspite_reactor_heat - 0.14 * cooling_factor * dt)
		if reactor_overheated_tripped and warspite_reactor_heat <= 60.0:
			reactor_overheated_tripped = false


func get_defense_summary() -> Dictionary:
	return {
		"presented_aspect": get_presented_aspect_name(),
		"aspect_shielded": (
			presented_aspect == PresentedAspect.PORT
			or presented_aspect == PresentedAspect.STARBOARD
		),
		"aspect_order_status": get_aspect_order_status(),
		"aspect_order_remaining_seconds": get_aspect_order_remaining_seconds(),
		"pending_aspect": _aspect_name(_pending_aspect),
		"hull_hp": warspite_hull_hp,
		"max_hull_hp": WARSPITE_MAX_HULL_HP,
		"port_sidewall_hp": warspite_port_sidewall_hp,
		"starboard_sidewall_hp": warspite_starboard_sidewall_hp,
		"max_sidewall_hp": WARSPITE_MAX_SIDEWALL_HP,
		"pd_probability": get_point_defense_probability(),
		"screen_pd_bonus_active": is_escort_screen_formation_established(),
		"mission_outcome": get_mission_outcome_name(),
		"last_defense_outcome": last_defense_outcome
	}


func toggle_auto_pause_on_salvo_warning() -> bool:
	auto_pause_on_salvo_warning = not auto_pause_on_salvo_warning
	return auto_pause_on_salvo_warning


func consume_auto_pause_reason() -> String:
	var reason: String = _pending_auto_pause_reason
	_pending_auto_pause_reason = ""
	return reason


func apply_missile_impact_damage(damage: float) -> void:
	assert(damage >= 0.0, "Damage must not be negative.")
	var remaining_damage: float = damage
	var absorbed_by_sidewall: bool = false
	if presented_aspect == PresentedAspect.PORT:
		var absorbed: float = minf(warspite_port_sidewall_hp, remaining_damage)
		warspite_port_sidewall_hp -= absorbed
		remaining_damage -= absorbed
		absorbed_by_sidewall = absorbed > 0.0
		if absorbed > 0.0:
			subsys_port_sw_hp = maxf(15.0, subsys_port_sw_hp - absorbed * 0.42)
	elif presented_aspect == PresentedAspect.STARBOARD:
		var absorbed: float = minf(warspite_starboard_sidewall_hp, remaining_damage)
		warspite_starboard_sidewall_hp -= absorbed
		remaining_damage -= absorbed
		absorbed_by_sidewall = absorbed > 0.0
		if absorbed > 0.0:
			subsys_stbd_sw_hp = maxf(15.0, subsys_stbd_sw_hp - absorbed * 0.42)

	if remaining_damage > 0.0:
		warspite_hull_hp = maxf(0.0, warspite_hull_hp - remaining_damage)
		crew_stress = clampf(crew_stress + 22.0, 0.0, 100.0)
		if _mission_rng.randf() < 0.5:
			subsys_reactor_hp = maxf(25.0, subsys_reactor_hp - 24.0)
			last_damaged_subsystem = "reactor"
		else:
			subsys_fire_control_hp = maxf(25.0, subsys_fire_control_hp - 24.0)
			last_damaged_subsystem = "fire_control"
	elif absorbed_by_sidewall:
		crew_stress = clampf(crew_stress + 12.0, 0.0, 100.0)

	if warspite_hull_hp <= 0.0:
		last_defense_outcome = "HULL_DESTROYED"
		mission_outcome = MissionOutcome.DEFEAT
	elif remaining_damage > 0.0:
		last_defense_outcome = "HULL_DAMAGED"
	elif absorbed_by_sidewall and last_defense_outcome != "HULL_DAMAGED":
		last_defense_outcome = "SIDEWALL_ABSORBED"


func _aspect_name(aspect: int) -> String:
	match aspect:
		PresentedAspect.PORT:
			return "PORT"
		PresentedAspect.STARBOARD:
			return "STARBOARD"
		PresentedAspect.AFT:
			return "AFT"
	return "FORE"


func _get_impact_summary_text() -> String:
	match last_defense_outcome:
		"SIDEWALL_ABSORBED":
			return "SIDEWALL ABSORBED IMPACT (%s %.0f%%)" % [
				get_presented_aspect_name(),
				(
					warspite_port_sidewall_hp
					if presented_aspect == PresentedAspect.PORT
					else warspite_starboard_sidewall_hp
				)
			]
		"HULL_DAMAGED":
			return "UNSHIELDED %s HIT  ·  HULL %.0f%%" % [
				get_presented_aspect_name(),
				warspite_hull_hp
			]
		"HULL_DESTROYED":
			return "FLAGSHIP DESTROYED  ·  MISSION FAILED"
	return "MISSILE IMPACT RESOLVED"


func _update_aspect_events() -> void:
	if (
		aspect_order_state == AspectOrderState.TRANSMITTING
		and _simulation.sim_time_seconds
		>= _aspect_order_delivery_time - ORDER_TIME_EPSILON
	):
		presented_aspect = _pending_aspect
		aspect_order_state = AspectOrderState.IDLE


func _update_salvo_warning() -> void:
	if (
		not _salvo_warning_triggered
		and _simulation.sim_time_seconds
		>= mission_data.cruiser_report_time_seconds - ORDER_TIME_EPSILON
	):
		_salvo_warning_triggered = true
		if auto_pause_on_salvo_warning:
			_pending_auto_pause_reason = "CONFIRMED SALVO LAUNCH AT T+14:00"

	if (
		flank_salvo_launched
		and not _flank_warning_triggered
		and _simulation.sim_time_seconds
		>= mission_data.flank_report_time_seconds - ORDER_TIME_EPSILON
	):
		_flank_warning_triggered = true
		if auto_pause_on_salvo_warning:
			_pending_auto_pause_reason = "FLANKING DESTROYER SALVO AT T+22:00"

	if (
		_wave_2_launched
		and not _wave_2_warning_triggered
		and _simulation.sim_time_seconds
		>= mission_data.wave_2_report_time_seconds - ORDER_TIME_EPSILON
	):
		_wave_2_warning_triggered = true
		if auto_pause_on_salvo_warning:
			_pending_auto_pause_reason = "CONFIRMED WAVE 2 SALVO AT T+24:00"


func _before_simulation_step() -> void:
	_update_ew_events()
	_update_aspect_events()
	_update_intercept_events()
	_update_hail_events()
	_update_salvo_warning()
	_update_missile_events()
	_update_missile_guidance()
	var ws_accel: PackedFloat64Array = _flagship_intercept_acceleration()
	if reactor_overdrive_active:
		ws_accel = _vector(ws_accel[0] * 1.25, ws_accel[1] * 1.25)
	_simulation.set_entity_acceleration("warspite", ws_accel)
	if (
		screen_order_state == ScreenOrderState.TRANSMITTING
		and _simulation.sim_time_seconds
		>= _screen_order_delivery_time - ORDER_TIME_EPSILON
	):
		screen_order_state = ScreenOrderState.ACTIVE
	if screen_order_state != ScreenOrderState.ACTIVE:
		# Keep escorts matching Warspite's cruise/maneuver acceleration so TG 14.2 flies together!
		_simulation.set_entity_acceleration("spitfire", ws_accel)
		_simulation.set_entity_acceleration("gallant", ws_accel)
		return

	var flagship: Dictionary = _simulation.get_entity_state("warspite")
	for entity_id in ["spitfire", "gallant"]:
		var escort: Dictionary = _simulation.get_entity_state(entity_id)
		_simulation.set_entity_acceleration(
			entity_id,
			_screen_acceleration(entity_id, escort, flagship)
		)


func _update_missile_guidance() -> void:
	# Smart PN-guided enemy missiles (maneuver toward Warspite within finite drive fuel endurance!)
	var flagship_state: Dictionary = _simulation.get_entity_state("warspite")
	var warspite_moved: bool = (
		flagship_state["position"][0] * flagship_state["position"][0]
		+ flagship_state["position"][1] * flagship_state["position"][1]
	) > (0.10 * LIGHT_MINUTE_M) * (0.10 * LIGHT_MINUTE_M)
	for enemy_msl in _enemy_missiles:
		if enemy_msl["state"] != EnemyMissileState.INBOUND:
			continue
		if not warspite_moved:
			_simulation.set_entity_acceleration(enemy_msl["id"], _vector(0.0, 0.0))
			continue
		var fuel_end: float = enemy_msl.get("fuel_end_time", enemy_msl["impact_time"] + 180.0)
		if _simulation.sim_time_seconds >= fuel_end:
			_simulation.set_entity_acceleration(enemy_msl["id"], _vector(0.0, 0.0))
			continue
		var e_accel: PackedFloat64Array = _compute_pn_guidance(
			enemy_msl["id"],
			"warspite",
			3.2,
			280000.0
		)
		_simulation.set_entity_acceleration(enemy_msl["id"], e_accel)

	for counter_msl in _counter_missiles:
		if counter_msl["state"] != CounterMissileState.IN_FLIGHT:
			continue
		var target_entry: Dictionary = _find_enemy_missile(counter_msl["target_id"])
		if target_entry.is_empty() or target_entry["state"] != EnemyMissileState.INBOUND:
			continue
		var accel: PackedFloat64Array = _compute_pn_guidance(
			counter_msl["id"],
			counter_msl["target_id"],
			mission_data.counter_missile_data.pn_navigation_constant,
			mission_data.counter_missile_data.max_lateral_acceleration_mps2
		)
		_simulation.set_entity_acceleration(counter_msl["id"], accel)
		_last_counter_guidance_accel_mps2 = _vector_length(accel)

	if not forward_wing_defeated:
		for offensive_msl in _offensive_missiles:
			if offensive_msl["state"] != OffensiveMissileState.IN_FLIGHT:
				continue
			var accel: PackedFloat64Array = _compute_pn_guidance(
				offensive_msl["id"],
				"forward_wing",
				mission_data.offensive_missile_data.pn_navigation_constant,
				mission_data.offensive_missile_data.max_lateral_acceleration_mps2
			)
			_simulation.set_entity_acceleration(offensive_msl["id"], accel)
			_last_offensive_guidance_accel_mps2 = _vector_length(accel)

	if not are_cruisers_neutralized():
		for warspite_msl in _warspite_missiles:
			if warspite_msl["state"] != OffensiveMissileState.IN_FLIGHT:
				continue
			var w_accel: PackedFloat64Array = _compute_pn_guidance(
				warspite_msl["id"],
				"cruisers",
				mission_data.offensive_missile_data.pn_navigation_constant,
				mission_data.offensive_missile_data.max_lateral_acceleration_mps2
			)
			_simulation.set_entity_acceleration(warspite_msl["id"], w_accel)

	for ecm in _enemy_counter_missiles:
		if ecm["state"] != CounterMissileState.IN_FLIGHT:
			continue
		var tgt_alive: bool = false
		for wmsl_ref in _warspite_missiles:
			if wmsl_ref["id"] == ecm["target_id"] and wmsl_ref["state"] == OffensiveMissileState.IN_FLIGHT:
				tgt_alive = true
				break
		if not tgt_alive:
			continue
		var ecm_accel: PackedFloat64Array = _compute_pn_guidance(
			ecm["id"],
			ecm["target_id"],
			mission_data.counter_missile_data.pn_navigation_constant,
			mission_data.counter_missile_data.max_lateral_acceleration_mps2
		)
		_simulation.set_entity_acceleration(ecm["id"], ecm_accel)

	# Close-range automatic energy weapons (lasers/grasers) within 1.5 lm — BOTH sides exchange fire!
	_update_engineering_systems(mission_data.fixed_step_seconds)
	_update_flagship_heading_and_aspect(mission_data.fixed_step_seconds)
	energy_weapons_firing = false
	enemy_energy_weapons_firing = false
	if (
		alert_state == AlertState.BATTLE_STATIONS
		and mission_outcome == MissionOutcome.IN_PROGRESS
		and not are_cruisers_neutralized()
		and get_cruiser_live_range_lm() <= ENERGY_WEAPON_RANGE_LM
	):
		energy_weapons_firing = true
		var laser_mult: float = 1.30 if reactor_overdrive_active else 1.0
		apply_cruiser_damage(ENERGY_WEAPON_DPS * laser_mult * mission_data.fixed_step_seconds)
		# Surviving hostile battlecruisers return energy broadside fire (scaled by their remaining hull integrity)
		if not are_cruisers_neutralized() and cruiser_group_hull_hp > 0.0:
			enemy_energy_weapons_firing = true
			var enemy_effectiveness: float = clampf(cruiser_group_hull_hp / 100.0, 0.35, 1.0)
			var incoming_dmg: float = ENEMY_ENERGY_WEAPON_DPS * enemy_effectiveness * mission_data.fixed_step_seconds
			if presented_aspect == PresentedAspect.PORT and warspite_port_sidewall_hp > 0.0:
				warspite_port_sidewall_hp = maxf(0.0, warspite_port_sidewall_hp - incoming_dmg * 1.25)
			elif presented_aspect == PresentedAspect.STARBOARD and warspite_starboard_sidewall_hp > 0.0:
				warspite_starboard_sidewall_hp = maxf(0.0, warspite_starboard_sidewall_hp - incoming_dmg * 1.25)
			else:
				warspite_hull_hp = maxf(0.0, warspite_hull_hp - incoming_dmg)
				if warspite_hull_hp <= 0.0:
					mission_outcome = MissionOutcome.DEFEAT

	# Disengaging enemy cruisers hyper out after disengagement burn
	if cruiser_group_state == CruiserGroupState.DISENGAGING:
		_simulation.set_entity_acceleration("cruisers", _vector(15000.0, 0.0))
		if (
			_cruiser_disengage_start_time >= 0.0
			and _simulation.sim_time_seconds >= _cruiser_disengage_start_time + CRUISER_HYPER_DISENGAGE_SECONDS - ORDER_TIME_EPSILON
		):
			cruiser_group_state = CruiserGroupState.HYPERED_OUT
			enemy_ai_state = EnemyAIState.RETREATING
	elif cruiser_group_state == CruiserGroupState.ACTIVE:
		_evaluate_cruiser_morale()

	# Marine boarding & intelligence capture progression once hostile cruisers surrender
	if cruiser_group_state == CruiserGroupState.SURRENDERED:
		if boarding_state == BoardingState.NOT_AVAILABLE:
			boarding_state = BoardingState.READY
		elif _boarding_start_time >= 0.0 and boarding_state != BoardingState.COMPLETED:
			var elapsed: float = _simulation.sim_time_seconds - _boarding_start_time
			if elapsed >= 110.0:
				boarding_state = BoardingState.COMPLETED
				intel_captured = true
				captured_faction_name = "The Vaelor Hegemony"
				if is_ghost_trail():
					gamma_boarded = true
					captured_intel_summary = (
						"Captured live Vaelor Hegemony transponder & nav-core from disguised Q-Ship 'Starlight Merchant'! "
						+ "Traces raider logistics directly to Depot 09 (Anvil Station) in Tarsis Reach."
					)
					mission_outcome = MissionOutcome.VICTORY
					last_defense_outcome = "GHOST_TRAIL_DECISIVE_VICTORY"
				else:
					captured_intel_summary = (
						"Captured encrypted nav-cores from VHCS Iron Talon & VHCS Black Spire (3rd Raider Squadron, "
						+ "The Vaelor Hegemony). Unlocks covert branch 'Operation Starfall' and grants +10% EW Track Quality "
						+ "against Vaelor Hegemony warships."
					)
				if auto_pause_on_salvo_warning:
					_pending_auto_pause_reason = "MARINE INTEL CAPTURED — THE VAELOR HEGEMONY IDENTIFIED"
			elif elapsed >= 70.0:
				boarding_state = BoardingState.SECURING_SHIP
			elif elapsed >= 35.0:
				boarding_state = BoardingState.DOCKING


func _compute_pn_guidance(
	missile_id: String,
	target_id: String,
	nav_constant: float,
	max_lat_accel: float
) -> PackedFloat64Array:
	var missile: Dictionary = _simulation.get_entity_state(missile_id)
	var target: Dictionary = _simulation.get_entity_state(target_id)
	var relative_position: PackedFloat64Array = _vector(
		target["position"][0] - missile["position"][0],
		target["position"][1] - missile["position"][1]
	)
	var relative_velocity: PackedFloat64Array = _vector(
		target["velocity"][0] - missile["velocity"][0],
		target["velocity"][1] - missile["velocity"][1]
	)
	return TacticalMath.proportional_navigation_acceleration(
		relative_position,
		relative_velocity,
		missile["velocity"],
		nav_constant,
		max_lat_accel
	)


func _find_enemy_missile(missile_id: String) -> Dictionary:
	for enemy_msl in _enemy_missiles:
		if enemy_msl["id"] == missile_id:
			return enemy_msl
	return {}


func _update_missile_events() -> void:
	# Mission 02A & 02B launch all enemy salvos via relative-timed mission event hooks
	# so long stealth/recon approaches never fire stale-timestamp waves!
	var allow_scheduled_enemy_waves: bool = (not is_operation_starfall()) and (not is_ghost_trail())
	if (
		allow_scheduled_enemy_waves
		and not _wave_1_launched
		and _simulation.sim_time_seconds
		>= mission_data.enemy_launch_time_seconds - ORDER_TIME_EPSILON
	):
		_launch_enemy_wave(
			"WAVE_1",
			mission_data.enemy_missile_data.salvo_size,
			8.0,
			mission_data.cruiser_report_time_seconds,
			mission_data.enemy_impact_time_seconds
		)
		_wave_1_launched = true
		enemy_ai_state = EnemyAIState.AMBUSH_WAVE_1

	if (
		allow_scheduled_enemy_waves
		and not _wave_2_launched
		and mission_data.wave_2_salvo_size > 0
		and _simulation.sim_time_seconds
		>= mission_data.wave_2_launch_time_seconds - ORDER_TIME_EPSILON
	):
		_launch_enemy_wave(
			"WAVE_2",
			mission_data.wave_2_salvo_size,
			8.0,
			mission_data.wave_2_report_time_seconds,
			mission_data.wave_2_impact_time_seconds
		)
		_wave_2_launched = true
		enemy_ai_state = EnemyAIState.WAVE_2_COMMITTED

	if (
		allow_scheduled_enemy_waves
		and not flank_salvo_launched
		and not flank_salvo_prevented
		and mission_data.flank_salvo_size > 0
		and _simulation.sim_time_seconds
		>= mission_data.flank_launch_time_seconds - ORDER_TIME_EPSILON
	):
		if forward_wing_defeated:
			flank_salvo_prevented = true
		else:
			_launch_enemy_wave(
				"FLANK",
				mission_data.flank_salvo_size,
				2.0,
				mission_data.flank_report_time_seconds,
				mission_data.flank_impact_time_seconds
			)
			flank_salvo_launched = true
			enemy_ai_state = EnemyAIState.FLANK_STRIKE

	if (
		enemy_missile_state == EnemyMissileState.INBOUND
		and counter_missile_state == CounterMissileState.TRANSMITTING
		and _simulation.sim_time_seconds
		>= _counter_missile_launch_time - ORDER_TIME_EPSILON
	):
		_launch_counter_missile()

	for counter_msl in _counter_missiles:
		if (
			counter_msl["state"] == CounterMissileState.IN_FLIGHT
			and _simulation.sim_time_seconds
			>= counter_msl["intercept_time"] - ORDER_TIME_EPSILON
		):
			var target_entry: Dictionary = _find_enemy_missile(counter_msl["target_id"])
			if target_entry.is_empty() or target_entry["state"] != EnemyMissileState.INBOUND:
				counter_msl["state"] = CounterMissileState.MISSED
			elif _mission_rng.randf() < _counter_missile_hit_probability:
				target_entry["state"] = EnemyMissileState.INTERCEPTED
				counter_msl["state"] = CounterMissileState.INTERCEPTED
			else:
				counter_msl["state"] = CounterMissileState.MISSED

	var flagship_for_hit: Dictionary = _simulation.get_entity_state("warspite")
	var flagship_moved: bool = (
		flagship_for_hit["position"][0] * flagship_for_hit["position"][0]
		+ flagship_for_hit["position"][1] * flagship_for_hit["position"][1]
	) > (0.10 * LIGHT_MINUTE_M) * (0.10 * LIGHT_MINUTE_M)
	for enemy_msl in _enemy_missiles:
		if enemy_msl["state"] != EnemyMissileState.INBOUND:
			continue
		if not flagship_moved:
			if _simulation.sim_time_seconds >= enemy_msl["impact_time"] - ORDER_TIME_EPSILON:
				if _mission_rng.randf() < get_point_defense_probability():
					enemy_msl["state"] = EnemyMissileState.PD_INTERCEPTED
				else:
					enemy_msl["state"] = EnemyMissileState.IMPACTED
					apply_missile_impact_damage(enemy_msl["damage"])
		else:
			var msl_state: Dictionary = _simulation.get_entity_state(enemy_msl["id"])
			var dx_m: float = flagship_for_hit["position"][0] - msl_state["position"][0]
			var dy_m: float = flagship_for_hit["position"][1] - msl_state["position"][1]
			var dist_m: float = sqrt(dx_m * dx_m + dy_m * dy_m)
			var fuel_end: float = enemy_msl.get("fuel_end_time", enemy_msl["impact_time"] + 180.0)
			if dist_m <= 0.22 * LIGHT_MINUTE_M:
				if _mission_rng.randf() < get_point_defense_probability():
					enemy_msl["state"] = EnemyMissileState.PD_INTERCEPTED
				else:
					enemy_msl["state"] = EnemyMissileState.IMPACTED
					apply_missile_impact_damage(enemy_msl["damage"])
			elif _simulation.sim_time_seconds >= fuel_end:
				# Missile drive fuel exhausted before reaching Warspite — evaded!
				enemy_msl["state"] = EnemyMissileState.EVADED
				last_defense_outcome = "ENEMY MISSILE OUT OF FUEL — EVADED"

	if (
		offensive_missile_state == OffensiveMissileState.TRANSMITTING
		and _simulation.sim_time_seconds
		>= _offensive_missile_launch_time - ORDER_TIME_EPSILON
	):
		_launch_offensive_missile()

	for offensive_msl in _offensive_missiles:
		if (
			offensive_msl["state"] == OffensiveMissileState.IN_FLIGHT
			and _simulation.sim_time_seconds
			>= offensive_msl["intercept_time"] - ORDER_TIME_EPSILON
		):
			if _mission_rng.randf() < _offensive_missile_hit_probability:
				offensive_msl["state"] = OffensiveMissileState.HIT
				if not forward_wing_defeated:
					forward_wing_defeated = true
					if not flank_salvo_launched:
						flank_salvo_prevented = true
					_recalculate_ew_state()
			else:
				offensive_msl["state"] = OffensiveMissileState.MISSED

	if (
		warspite_salvo_state == OffensiveMissileState.TRANSMITTING
		and _simulation.sim_time_seconds
		>= _warspite_salvo_launch_time - ORDER_TIME_EPSILON
	):
		_launch_warspite_broadside()

	if (
		_enemy_cm_pending_launch_time > 0.0
		and _simulation.sim_time_seconds >= _enemy_cm_pending_launch_time - ORDER_TIME_EPSILON
	):
		_launch_enemy_counter_missiles()

	for ecm in _enemy_counter_missiles:
		if (
			ecm["state"] == CounterMissileState.IN_FLIGHT
			and _simulation.sim_time_seconds >= ecm["intercept_time"] - ORDER_TIME_EPSILON
		):
			var target_live: Dictionary = {}
			for wmsl in _warspite_missiles:
				if wmsl["id"] == ecm["target_id"] and wmsl["state"] == OffensiveMissileState.IN_FLIGHT:
					target_live = wmsl
					break
			if not target_live.is_empty() and _mission_rng.randf() < ecm["hit_probability"]:
				ecm["state"] = CounterMissileState.INTERCEPTED
				target_live["state"] = OffensiveMissileState.MISSED
			else:
				ecm["state"] = CounterMissileState.MISSED

	for warspite_msl in _warspite_missiles:
		if (
			warspite_msl["state"] == OffensiveMissileState.IN_FLIGHT
			and _simulation.sim_time_seconds
			>= warspite_msl["intercept_time"] - ORDER_TIME_EPSILON
		):
			var fc_pen: float = (1.0 - subsys_fire_control_hp / 100.0) * 0.14
			var eff_hit_p: float = clampf(
				_warspite_salvo_hit_probability + float(warspite_msl.get("hit_bonus", 0.0)) - fc_pen,
				0.10,
				0.96
			)
			if not are_cruisers_neutralized() and _mission_rng.randf() < eff_hit_p:
				warspite_msl["state"] = OffensiveMissileState.HIT
				apply_cruiser_damage(WARSPITE_BROADSIDE_DAMAGE)
			else:
				warspite_msl["state"] = OffensiveMissileState.MISSED

	_sync_salvo_states()


func _all_scheduled_waves_launched() -> bool:
	if not _wave_1_launched:
		return false
	if mission_data.wave_2_salvo_size > 0 and not _wave_2_launched:
		return false
	if (
		mission_data.flank_salvo_size > 0
		and not flank_salvo_launched
		and not flank_salvo_prevented
		and not forward_wing_defeated
	):
		return false
	return true


func _sync_salvo_states() -> void:
	if warspite_hull_hp <= 0.0:
		mission_outcome = MissionOutcome.DEFEAT

	if not _enemy_missiles.is_empty():
		var summary: Dictionary = get_salvo_summary()
		if summary["enemy_inbound"] > 0:
			enemy_missile_state = EnemyMissileState.INBOUND
		else:
			if (
				counter_missile_state == CounterMissileState.TRANSMITTING
				or counter_missile_state == CounterMissileState.IN_FLIGHT
			):
				for counter_msl in _counter_missiles:
					if counter_msl["state"] == CounterMissileState.IN_FLIGHT:
						counter_msl["state"] = CounterMissileState.MISSED
			if summary["enemy_impacted"] > 0:
				enemy_missile_state = EnemyMissileState.IMPACTED
			elif summary["enemy_pd_intercepted"] > 0:
				enemy_missile_state = EnemyMissileState.PD_INTERCEPTED
				if last_defense_outcome == "NONE":
					last_defense_outcome = "POINT_DEFENSE"
			else:
				enemy_missile_state = EnemyMissileState.INTERCEPTED
				if last_defense_outcome == "NONE":
					last_defense_outcome = "COUNTER_MISSILE"

			if _all_scheduled_waves_launched() and mission_outcome == MissionOutcome.IN_PROGRESS:
				_evaluate_cruiser_morale()
				if are_cruisers_neutralized() and caledon_orbit_achieved:
					enemy_ai_state = EnemyAIState.RETREATING
					mission_outcome = (
						MissionOutcome.DEFEAT
						if warspite_hull_hp <= 0.0
						else MissionOutcome.VICTORY
					)

	if not _counter_missiles.is_empty() and counter_missile_state != CounterMissileState.TRANSMITTING:
		var cm_in_flight: int = 0
		var cm_hits: int = 0
		for counter_msl in _counter_missiles:
			if counter_msl["state"] == CounterMissileState.IN_FLIGHT:
				cm_in_flight += 1
			elif counter_msl["state"] == CounterMissileState.INTERCEPTED:
				cm_hits += 1
		if cm_in_flight > 0:
			counter_missile_state = CounterMissileState.IN_FLIGHT
		elif cm_hits > 0:
			counter_missile_state = CounterMissileState.INTERCEPTED
		else:
			counter_missile_state = CounterMissileState.MISSED

	if not _offensive_missiles.is_empty() and offensive_missile_state != OffensiveMissileState.TRANSMITTING:
		var off_in_flight: int = 0
		var off_hits: int = 0
		for offensive_msl in _offensive_missiles:
			if offensive_msl["state"] == OffensiveMissileState.IN_FLIGHT:
				off_in_flight += 1
			elif offensive_msl["state"] == OffensiveMissileState.HIT:
				off_hits += 1
		if off_in_flight > 0:
			offensive_missile_state = OffensiveMissileState.IN_FLIGHT
		elif off_hits > 0:
			offensive_missile_state = OffensiveMissileState.HIT
		else:
			offensive_missile_state = OffensiveMissileState.MISSED


	if not _warspite_missiles.is_empty() and warspite_salvo_state != OffensiveMissileState.TRANSMITTING:
		var w_in_flight: int = 0
		var w_hits: int = 0
		for warspite_msl in _warspite_missiles:
			if warspite_msl["state"] == OffensiveMissileState.IN_FLIGHT:
				w_in_flight += 1
			elif warspite_msl["state"] == OffensiveMissileState.HIT:
				w_hits += 1
		if w_in_flight > 0:
			warspite_salvo_state = OffensiveMissileState.IN_FLIGHT
		elif w_hits > 0:
			warspite_salvo_state = OffensiveMissileState.HIT
		else:
			warspite_salvo_state = OffensiveMissileState.MISSED


func _launch_enemy_wave(
	wave_tag: String,
	salvo_count: int,
	launch_range_lm: float,
	report_time: float,
	impact_time: float,
	origin_y_lm: float = 0.0
) -> void:
	var count: int = maxi(1, salvo_count)
	var spread_lm: float = mission_data.enemy_missile_data.lateral_spread_lm
	var flight_seconds: float = maxf(1.0, impact_time - _simulation.sim_time_seconds)
	for i in range(count):
		var offset_fraction: float = (
			0.0 if count == 1
			else (float(i) / float(count - 1) - 0.5) * 2.0
		)
		var origin_lm: Vector2 = Vector2(launch_range_lm, origin_y_lm + offset_fraction * spread_lm)
		var origin_m: PackedFloat64Array = _vector(
			origin_lm.x * LIGHT_MINUTE_M,
			origin_lm.y * LIGHT_MINUTE_M
		)
		var flagship_now: Dictionary = _simulation.get_entity_state("warspite")
		var aim_dx: float = flagship_now["position"][0] - origin_m[0]
		var aim_dy: float = flagship_now["position"][1] - origin_m[1]
		var aim_dist: float = sqrt(aim_dx * aim_dx + aim_dy * aim_dy)
		var nom_speed: float = (
			minf(aim_dist / flight_seconds, LIGHT_SPEED_MPS * 0.45)
			if (is_ghost_trail() or is_operation_starfall()) and aim_dist > 1.0
			else _vector_length(origin_m) / flight_seconds
		)
		var velocity_m: PackedFloat64Array = (
			_vector(aim_dx / aim_dist * nom_speed, aim_dy / aim_dist * nom_speed)
			if aim_dist > 1.0
			else _vector(-origin_m[0] / flight_seconds, -origin_m[1] / flight_seconds)
		)
		var missile_id: String = "enemy_missile_%s_%d" % [wave_tag.to_lower(), i]
		_simulation.register_entity(
			missile_id,
			origin_m,
			velocity_m,
			_vector(0.0, 0.0)
		)
		_enemy_missiles.append({
			"id": missile_id,
			"wave": wave_tag,
			"state": EnemyMissileState.INBOUND,
			"origin_lm": origin_lm,
			"origin_m": origin_m.duplicate(),
			"target_lm": Vector2.ZERO,
			"target_m": flagship_now["position"].duplicate(),
			"report_time": report_time,
			"impact_time": impact_time,
			"fuel_end_time": impact_time + 180.0,
			"damage": mission_data.enemy_missile_data.warhead_damage
		})
	enemy_missile_state = EnemyMissileState.INBOUND


func _screen_acceleration(
	entity_id: String,
	escort: Dictionary,
	flagship: Dictionary
) -> PackedFloat64Array:
	var offset: PackedFloat64Array = _screen_position_offset(entity_id)
	var position_error: PackedFloat64Array = _vector(
		flagship["position"][0] + offset[0] - escort["position"][0],
		flagship["position"][1] + offset[1] - escort["position"][1]
	)
	var relative_velocity: PackedFloat64Array = _vector(
		escort["velocity"][0] - flagship["velocity"][0],
		escort["velocity"][1] - flagship["velocity"][1]
	)
	var distance: float = _vector_length(position_error)
	var relative_speed: float = _vector_length(relative_velocity)
	if (
		distance <= SCREEN_POSITION_TOLERANCE_M
		and relative_speed <= SCREEN_VELOCITY_TOLERANCE_MPS
	):
		return flagship["acceleration"]

	var desired_velocity: PackedFloat64Array = _vector(
		flagship["velocity"][0],
		flagship["velocity"][1]
	)
	var max_accel: float = mission_data.escort_screen_max_acceleration_mps2
	if distance > SCREEN_POSITION_TOLERANCE_M:
		var desired_speed: float = minf(
			SCREEN_MAX_SPEED_MPS,
			sqrt(2.0 * max_accel * distance)
		)
		desired_velocity = _vector(
			flagship["velocity"][0] + position_error[0] / distance * desired_speed,
			flagship["velocity"][1] + position_error[1] / distance * desired_speed
		)
	var acceleration: PackedFloat64Array = _vector(
		(desired_velocity[0] - escort["velocity"][0])
		/ SCREEN_VELOCITY_RESPONSE_SECONDS,
		(desired_velocity[1] - escort["velocity"][1])
		/ SCREEN_VELOCITY_RESPONSE_SECONDS
	)
	var acceleration_magnitude: float = _vector_length(acceleration)
	if acceleration_magnitude > max_accel:
		var scale: float = max_accel / acceleration_magnitude
		acceleration = _vector(acceleration[0] * scale, acceleration[1] * scale)
	return acceleration


func _screen_position_offset(entity_id: String) -> PackedFloat64Array:
	match entity_id:
		"spitfire":
			return _vector(0.015 * LIGHT_MINUTE_M, 0.02 * LIGHT_MINUTE_M)
		"gallant":
			return _vector(0.015 * LIGHT_MINUTE_M, -0.02 * LIGHT_MINUTE_M)
	assert(false, "Unknown escort ID: " + entity_id)
	return _vector(0.0, 0.0)


func _vector_length(value: PackedFloat64Array) -> float:
	return sqrt(value[0] * value[0] + value[1] * value[1])


func get_next_event_text() -> String:
	var time_now: float = _simulation.sim_time_seconds
	if is_ghost_trail():
		if mission_outcome == MissionOutcome.VICTORY:
			return "Ghost Trail accomplished — Vaelor unmasked!"
		if mission_outcome == MissionOutcome.DEFEAT:
			return "Ghost Trail failed — flagship destroyed"
		if mission_outcome == MissionOutcome.ESCAPED:
			return "Interdiction failed — runner escaped"
		if not gamma_unmasked:
			return "ROE HOLD · Close <=4.0 lm to scan convoys"
		if cruiser_group_state == CruiserGroupState.SURRENDERED:
			return "Q-SHIP CRIPPLED · Launch Marines in COMMS!"
		return "Q-SHIP FLEEING · Oakhaven ETA %s" % _format_duration(get_gamma_escape_remaining_seconds())
	if is_operation_starfall():
		if mission_outcome == MissionOutcome.VICTORY:
			return "Operation Starfall accomplished — Anvil Station destroyed"
		if mission_outcome == MissionOutcome.DEFEAT:
			return "Operation Starfall failed — flagship destroyed"
		if mission_outcome == MissionOutcome.ESCAPED:
			return "Hyper-translation complete — Raid aborted"
		if anvil_station_destroyed:
			if intercept_order_state == InterceptOrderState.ACTIVE and intercept_course == InterceptCourse.HYPER_OUT:
				return "ANVIL DESTROYED · Extract ETA %s" % _format_duration(get_hyper_limit_eta_seconds())
			return "ANVIL DESTROYED · Plot HYPER OUT!"
		if not tarsis_alarm_triggered:
			return "EMCON · %s" % (
				"Spectre spoofing pickets" if picket_spoofed_by_decoy else "Passive approach"
			)
		if not hammerfall_undocked:
			return "ALARM · Spool %s · Relief %s" % [
				_format_duration(get_hammerfall_spool_remaining_seconds()),
				_format_duration(get_relief_squadron_eta_seconds())
			]
		if not relief_squadron_arrived:
			return "HAMMERFALL LIVE · Relief %s" % _format_duration(
				get_relief_squadron_eta_seconds()
			)
		return "RELIEF IN SYSTEM — EXTRACT!"
	if mission_outcome == MissionOutcome.VICTORY:
		return "Mission 01 accomplished — raiders retreating"
	if mission_outcome == MissionOutcome.DEFEAT:
		return "Mission failed — flagship destroyed"
	if mission_outcome == MissionOutcome.ESCAPED:
		return "Hyper-translation complete — Task Group escaped"
	if (
		intercept_order_state == InterceptOrderState.ACTIVE
		and intercept_course == InterceptCourse.HYPER_OUT
		and not hyper_out_contested
	):
		return "Hyper-Limit transit ETA %s (CLEAR ESCAPE)" % _format_duration(
			get_hyper_limit_eta_seconds()
		)
	if time_now < mission_data.destroyer_report_time_seconds:
		return "Approach to Caledon Prime  ·  Passive watch"
	if counter_missile_state == CounterMissileState.IN_FLIGHT:
		return "Counter-missile intercept in %s" % _format_duration(
			_counter_missile_intercept_time - time_now
		)
	var reported_inbound: Array[Dictionary] = get_reported_inbound_enemy_missiles()
	if not reported_inbound.is_empty():
		var earliest_impact: float = INF
		for enemy_msl in reported_inbound:
			earliest_impact = minf(earliest_impact, enemy_msl["impact_time"])
		return "Inbound salvo (%d) impact in %s" % [
			reported_inbound.size(),
			_format_duration(earliest_impact - time_now)
		]
	if time_now < mission_data.cruiser_report_time_seconds:
		return "Forward contacts tracked  ·  Monitoring outer system"
	return "Monitoring long-range cruiser tracks"


func _register_scenario_entities() -> void:
	var zero: PackedFloat64Array = _vector(0.0, 0.0)
	var enemy_speed: float = LIGHT_SPEED_MPS * 0.01
	_register_at_mission_start("warspite", _vector(0.0, 0.0), zero, zero)
	_register_at_mission_start(
		"spitfire",
		_vector(-0.025 * LIGHT_MINUTE_M, 0.02 * LIGHT_MINUTE_M),
		_vector(0.0, -0.001 * LIGHT_SPEED_MPS),
		zero
	)
	_register_at_mission_start(
		"gallant",
		_vector(-0.025 * LIGHT_MINUTE_M, -0.02 * LIGHT_MINUTE_M),
		_vector(0.0, 0.001 * LIGHT_SPEED_MPS),
		zero
	)
	_register_at_mission_start(
		"anomaly",
		_vector(6.0 * LIGHT_MINUTE_M, 0.0),
		_vector(-0.45 * enemy_speed, 0.2 * enemy_speed),
		zero
	)
	_register_at_mission_start(
		"forward_wing",
		_vector((6.6 if is_ghost_trail() else 2.0) * LIGHT_MINUTE_M, (-1.9 if is_ghost_trail() else 0.0) * LIGHT_MINUTE_M),
		zero if is_ghost_trail() else _vector(-enemy_speed, 0.3 * enemy_speed),
		zero
	)
	_register_at_mission_start(
		"cruisers",
		_vector((5.8 if is_ghost_trail() else (7.8 if is_operation_starfall() else 8.0)) * LIGHT_MINUTE_M, (0.3 if is_ghost_trail() else 0.0) * LIGHT_MINUTE_M),
		_vector(0.22 * enemy_speed, 0.02 * enemy_speed) if is_ghost_trail() else (zero if is_operation_starfall() else _vector(-0.25 * enemy_speed, -0.1 * enemy_speed)),
		zero
	)
	if is_ghost_trail():
		_register_at_mission_start("convoy_alpha", _vector(5.2 * LIGHT_MINUTE_M, 2.2 * LIGHT_MINUTE_M), _vector(0.25 * enemy_speed, -0.05 * enemy_speed), zero)
		_register_at_mission_start("convoy_beta", _vector(5.6 * LIGHT_MINUTE_M, -2.1 * LIGHT_MINUTE_M), _vector(0.25 * enemy_speed, 0.04 * enemy_speed), zero)


func _register_at_mission_start(
	entity_id: String,
	position_at_mission_start: PackedFloat64Array,
	velocity: PackedFloat64Array,
	acceleration: PackedFloat64Array
) -> void:
	var position_at_pre_roll: PackedFloat64Array = TacticalMath.advance_position(
		position_at_mission_start,
		_vector(-velocity[0], -velocity[1]),
		_vector(0.0, 0.0),
		PRE_MISSION_HISTORY_SECONDS
	)
	_simulation.register_entity(
		entity_id,
		position_at_pre_roll,
		velocity,
		acceleration
	)


func _target_entity_id(contact_id: String) -> String:
	match contact_id:
		"ghost":
			return "anomaly"
		"destroyers":
			return "forward_wing"
		"cruisers":
			return "cruisers"
		"convoy_alpha":
			return "convoy_alpha"
		"convoy_beta":
			return "convoy_beta"
	assert(false, "Unknown contact ID: " + contact_id)
	return ""


func _relative_light_minutes(
	position: PackedFloat64Array,
	origin: PackedFloat64Array
) -> Vector2:
	return Vector2(
		(position[0] - origin[0]) / LIGHT_MINUTE_M,
		(position[1] - origin[1]) / LIGHT_MINUTE_M
	)


func _format_duration(time_seconds: float) -> String:
	var total_seconds: int = int(floor(maxf(time_seconds, 0.0)))
	return "%02d:%02d" % [total_seconds / 60, total_seconds % 60]


func _vector(x: float, y: float) -> PackedFloat64Array:
	return PackedFloat64Array([x, y])
