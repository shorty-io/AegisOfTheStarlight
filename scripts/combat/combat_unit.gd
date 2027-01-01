class_name CombatUnit
extends RefCounted

# Universal combat entity for Aegis of the Starlight:
# Represents ANY ship, orbital station, merchant convoy, or disguised Q-ship
# driven purely by ShipData + tactical state (no mission-specific hardcoding).

const CombatConstantsRef = preload("res://scripts/combat/combat_constants.gd")
const LIGHT_SPEED_MPS: float = CombatConstantsRef.LIGHT_SPEED_MPS
const LIGHT_MINUTE_M: float = CombatConstantsRef.LIGHT_MINUTE_M

enum IFF {
	FRIENDLY,
	NEUTRAL,
	CIVILIAN,
	HOSTILE
}

enum Status {
	ACTIVE,
	DISENGAGING,
	SURRENDERED,
	DESTROYED,
	HYPERED_OUT
}

enum Aspect {
	FORE,
	PORT,
	STARBOARD,
	AFT
}

enum SensorMode {
	PASSIVE,
	ACTIVE
}

enum DriveState {
	OFFLINE,
	SPINNING_UP,
	ONLINE
}

enum PowerPosture {
	BALANCED,
	BRACE_PD,
	FLANK_BURN
}

enum EscortStance {
	AEGIS_SCREEN,
	FORWARD_PICKET,
	FLANK_HAMMER
}

enum AIBehavior {
	PLAYER_CONTROLLED,
	FORMATION_ESCORT,
	STATIONARY_DEFENSE,
	RAIDER_CRUISER,
	PICKET_DESTROYER,
	CONVOY_TRANSIT,
	BLOCKADE_RUNNER,
	AMBUSH_LURK,
	COLD_DOCKED,
	ALLIED_TASK_FORCE
}

# Identity & metadata
var unit_id: String = ""
var display_name: String = ""
var hull_class: String = "CL"
var faction_id: String = "RANS"
var model_id: String = ""
var iff: int = IFF.FRIENDLY
var status: int = Status.ACTIVE
var ai_behavior: int = AIBehavior.PLAYER_CONTROLLED
var is_flagship: bool = false
var is_capital: bool = false
var can_surrender: bool = false
var can_hyper: bool = true
var visible_on_sensors: bool = true
var drive_state: int = DriveState.ONLINE
var wedge_spinup_seconds: float = 45.0
var wedge_ready_time: float = -1.0
var wedge_detection_range_lm: float = 12.0
var cold_detection_range_lm: float = 0.45
var weapon_flare_until: float = -1.0
var ai_wake_range_lm: float = 0.0
var detection_range_lm: float = 0.0
var has_transponder_scanner: bool = false

# ShipData & weapon templates
var ship_data: Resource = null
var strike_missile_data: Resource = null
var cm_missile_data: Resource = null
var ew_missile_data: Resource = null
var ew_missile_id: String = ""

# Integrity & layered defense
var max_hull_hp: float = 100.0
var hull_hp: float = 100.0
var max_sidewall_hp: float = 100.0
var port_sidewall_hp: float = 100.0
var starboard_sidewall_hp: float = 100.0
var sidewall_regen_per_s: float = 0.25
var armor_rating: float = 0.20
var base_pd_probability: float = 0.25
var screen_pd_bonus: float = 0.0
var presented_aspect: int = Aspect.FORE

# Subsystems (0-100%)
var subsys_port_sw_hp: float = 100.0
var subsys_stbd_sw_hp: float = 100.0
var subsys_reactor_hp: float = 100.0
var subsys_fire_control_hp: float = 100.0

# Weapons & magazines
var strike_tubes: int = 4
var strike_tubes_damaged: int = 0
var strike_salvos_max: int = 4
var strike_salvos_remaining: int = 4
var strike_range_lm: float = 7.5
var strike_reload_seconds: float = 90.0
var strike_reload_ready_time: float = -1.0

var cm_tubes: int = 4
var cm_salvos_max: int = 3
var cm_salvos_remaining: int = 3
var cm_reload_seconds: float = 45.0
var cm_reload_ready_time: float = -1.0

# Mixed-Salvo EW Penetration-Aid Missiles (e.g. RANS-EW Mirage)
var ew_decoy_salvos_max: int = 0
var ew_decoy_salvos_remaining: int = 0
var ew_decoy_mix_ratio: float = 0.25

var energy_range_lm: float = 1.5
var energy_dps: float = 0.6

# Kinematics & formation
var max_acceleration_mps2: float = 20000.0
var max_speed_mps: float = LIGHT_SPEED_MPS * 0.08
var follow_leader_id: String = ""
var formation_offset_m: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])
var waypoint_active: bool = false
var waypoint_m: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])
var intercept_target_id: String = ""
var intercept_mode: String = ""
var hyper_out_active: bool = false
var reactor_overdrive: bool = false

# Proactive Commander Controls: Roll Ship, Reactor Power Posture & Escort Tasking
var power_posture: int = PowerPosture.BALANCED
var reactor_heat: float = 0.0
var reactor_overheated: bool = false
var roll_remaining_s: float = 0.0
var roll_duration_s: float = 8.0
var roll_target_aspect: int = Aspect.PORT
var escort_stance: int = EscortStance.AEGIS_SCREEN
var task_group_id: String = ""
var tf_directive: String = "HOLD_SECTOR"
var tf_target_id: String = ""
var ai_pending_feint_followup_time: float = -1.0
var ai_pending_feint_target_id: String = ""

# Sensors, EW & Recon / Q-Ship stealth state
var sensor_mode: int = SensorMode.PASSIVE
var sensor_strength_passive: float = 8.0
var sensor_strength_active: float = 16.0
var ew_jammer_strength: float = 0.0
var ew_decoy_strength: float = 0.0
var ew_decoy_charges: int = 0
var ew_decoy_active_remaining: float = 0.0
var transponder_scanner_range_lm: float = 4.0
var transponder_scanned: bool = false
var transponder_spoofed: bool = false
var true_display_name: String = ""
var true_faction_id: String = ""
var unmasked: bool = false
var boarded: bool = false

# Morale & AI timers
var disengage_hull_ratio: float = 0.40
var surrender_hull_ratio: float = 0.25
var disengage_start_time: float = -1.0
var disengage_duration_seconds: float = 180.0
var hyper_escape_seconds: float = 900.0
var hyper_escape_time: float = -1.0
var cold_start_ready_time: float = -1.0
var ai_alerted: bool = false
var ai_alert_time: float = -1.0
var ai_next_fire_time: float = -1.0
var ai_auto_cm: bool = false
var ai_escape_accel_m: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])


static func from_ship_data(
	p_unit_id: String,
	p_ship_data: Resource,
	config: Dictionary = {}
):
	var u = new()
	u.unit_id = p_unit_id
	u.ship_data = p_ship_data

	if p_ship_data != null:
		u.display_name = str(config.get("display_name", p_ship_data.display_name))
		u.hull_class = str(config.get("hull_class", p_ship_data.hull_class))
		u.faction_id = str(config.get("faction_id", p_ship_data.faction_id))
		u.max_hull_hp = float(config.get("max_hull_hp", p_ship_data.max_hull_hp))
		u.max_sidewall_hp = float(config.get("max_sidewall_hp", p_ship_data.max_sidewall_hp))
		u.sidewall_regen_per_s = float(config.get("sidewall_regen_per_s", p_ship_data.sidewall_regen_per_s))
		u.armor_rating = clampf(float(config.get("armor_rating", p_ship_data.armor_rating)), 0.0, 0.75)
		u.base_pd_probability = float(config.get("base_pd_probability", p_ship_data.base_pd_probability))
		u.screen_pd_bonus = float(config.get("screen_pd_bonus", p_ship_data.screen_pd_bonus))
		u.sensor_strength_passive = float(config.get("sensor_strength_passive", p_ship_data.sensor_strength_passive))
		u.sensor_strength_active = float(config.get("sensor_strength_active", p_ship_data.sensor_strength_active))
		u.max_acceleration_mps2 = float(config.get("max_acceleration_mps2", p_ship_data.max_acceleration_mps2))
		u.max_speed_mps = float(config.get("max_speed_c", maxf(0.05, p_ship_data.max_speed_c))) * LIGHT_SPEED_MPS
		u.strike_tubes = int(config.get("strike_tubes", p_ship_data.broadside_tubes))
		u.cm_tubes = int(config.get("cm_tubes", p_ship_data.cm_tubes))
		u.energy_dps = float(config.get("energy_dps", p_ship_data.energy_weapon_dps))
		u.energy_range_lm = float(config.get("energy_range_lm", p_ship_data.energy_range_lm))
		var cap_salvos: int = p_ship_data.get_broadside_salvos_capacity() if p_ship_data.has_method("get_broadside_salvos_capacity") else 4
		u.strike_salvos_max = int(config.get("strike_salvos_max", cap_salvos))
		u.cm_salvos_max = int(config.get("cm_salvos_max", maxi(0, int(p_ship_data.cm_magazine_capacity / maxi(1, u.cm_tubes))) if u.cm_tubes > 0 else 0))
		var is_friendly_ship: bool = int(config.get("iff", IFF.FRIENDLY)) == IFF.FRIENDLY
		var default_reload: float = maxf(30.0, p_ship_data.tube_reload_seconds * 2.0) if is_friendly_ship else maxf(55.0, p_ship_data.tube_reload_seconds * 2.8)
		u.strike_reload_seconds = float(config.get("strike_reload_seconds", default_reload))
	else:
		u.display_name = str(config.get("display_name", p_unit_id))
		u.hull_class = str(config.get("hull_class", "CL"))
		u.faction_id = str(config.get("faction_id", "RANS"))
		u.max_hull_hp = float(config.get("max_hull_hp", 100.0))
		u.max_sidewall_hp = float(config.get("max_sidewall_hp", 100.0))
		u.armor_rating = clampf(float(config.get("armor_rating", 0.20)), 0.0, 0.75)
		u.strike_salvos_max = int(config.get("strike_salvos_max", 4))
		u.cm_salvos_max = int(config.get("cm_salvos_max", 2))
		u.strike_reload_seconds = float(config.get("strike_reload_seconds", 60.0))

	u.hull_hp = float(config.get("hull_hp", u.max_hull_hp))
	u.port_sidewall_hp = float(config.get("port_sidewall_hp", u.max_sidewall_hp))
	u.starboard_sidewall_hp = float(config.get("starboard_sidewall_hp", u.max_sidewall_hp))
	u.strike_salvos_remaining = int(config.get("strike_salvos_remaining", u.strike_salvos_max))
	u.cm_salvos_remaining = int(config.get("cm_salvos_remaining", u.cm_salvos_max))
	u.strike_range_lm = float(config.get("strike_range_lm", 7.5))
	u.cm_reload_seconds = float(config.get("cm_reload_seconds", 55.0 if int(config.get("iff", IFF.FRIENDLY)) == IFF.FRIENDLY else 45.0))
	u.ai_auto_cm = bool(config.get("ai_auto_cm", false))
	u.iff = int(config.get("iff", IFF.FRIENDLY))
	u.ai_behavior = int(config.get("ai_behavior", AIBehavior.PLAYER_CONTROLLED))
	u.model_id = str(config.get("model_id", ""))
	u.is_flagship = bool(config.get("is_flagship", false))
	u.is_capital = bool(config.get("is_capital", u.hull_class in CombatConstantsRef.CAPITAL_HULL_CLASSES))
	u.can_surrender = bool(config.get("can_surrender", u.hull_class in CombatConstantsRef.SURRENDER_CAPABLE_HULL_CLASSES))
	u.can_hyper = bool(config.get("can_hyper", u.hull_class != "STATION"))
	var default_drive: int = DriveState.ONLINE
	if u.ai_behavior == AIBehavior.COLD_DOCKED or u.ai_behavior == AIBehavior.AMBUSH_LURK:
		default_drive = DriveState.OFFLINE
	u.drive_state = int(config.get("drive_state", default_drive))
	var default_spinup: float = 0.0 if u.hull_class == "STATION" else 360.0
	u.wedge_spinup_seconds = float(config.get("wedge_spinup_seconds", default_spinup))
	u.wedge_detection_range_lm = float(config.get("wedge_detection_range_lm", 12.0))
	u.cold_detection_range_lm = float(config.get("cold_detection_range_lm", 0.45))
	u.ai_wake_range_lm = float(config.get("ai_wake_range_lm", 0.0))
	var default_vis: bool = (
		u.iff == IFF.FRIENDLY
		or u.hull_class == "STATION"
		or u.drive_state != DriveState.OFFLINE
	)
	u.visible_on_sensors = bool(config.get("visible_on_sensors", default_vis))
	if u.drive_state == DriveState.OFFLINE:
		u.port_sidewall_hp = 0.0
		u.starboard_sidewall_hp = 0.0
	u.detection_range_lm = float(config.get("detection_range_lm", 0.0))
	u.sensor_mode = int(config.get("sensor_mode", SensorMode.PASSIVE))
	u.has_transponder_scanner = bool(config.get("has_transponder_scanner", u.hull_class == "FF"))
	u.transponder_scanner_range_lm = float(config.get("transponder_scanner_range_lm", 4.0))
	u.follow_leader_id = str(config.get("follow_leader_id", ""))
	u.task_group_id = str(config.get("task_group_id", ""))
	u.tf_directive = str(config.get("tf_directive", "HOLD_SECTOR"))
	u.tf_target_id = str(config.get("tf_target_id", ""))
	if config.has("formation_offset_lm"):
		var off: Vector2 = config["formation_offset_lm"]
		u.formation_offset_m = PackedFloat64Array([off.x * LIGHT_MINUTE_M, off.y * LIGHT_MINUTE_M])
	if config.has("waypoint_lm"):
		var wp: Vector2 = config["waypoint_lm"]
		u.waypoint_m = PackedFloat64Array([wp.x * LIGHT_MINUTE_M, wp.y * LIGHT_MINUTE_M])
		u.waypoint_active = true
	if config.has("max_acceleration_mps2"):
		u.max_acceleration_mps2 = float(config["max_acceleration_mps2"])
	if config.has("max_speed_c"):
		u.max_speed_mps = float(config["max_speed_c"]) * LIGHT_SPEED_MPS
	u.ew_jammer_strength = float(config.get("ew_jammer_strength", 0.0))
	u.ew_decoy_strength = float(config.get("ew_decoy_strength", 0.0))
	u.ew_decoy_charges = int(config.get("ew_decoy_charges", 0))
	var is_dauntless: bool = (p_ship_data != null and str(p_ship_data.ship_id) == "rans_dauntless_bc")
	u.ew_missile_id = str(config.get("ew_missile_id", "rans_mirage_ew" if is_dauntless else ""))
	u.ew_decoy_salvos_max = int(config.get("ew_decoy_salvos_max", 4 if is_dauntless else 0))
	u.ew_decoy_salvos_remaining = int(config.get("ew_decoy_salvos_remaining", u.ew_decoy_salvos_max))
	u.ew_decoy_mix_ratio = clampf(float(config.get("ew_decoy_mix_ratio", 0.25)), 0.15, 0.50)
	u.transponder_spoofed = bool(config.get("transponder_spoofed", false))
	u.true_display_name = str(config.get("true_display_name", u.display_name))
	u.true_faction_id = str(config.get("true_faction_id", u.faction_id))
	u.disengage_hull_ratio = float(config.get("disengage_hull_ratio", 0.40))
	u.surrender_hull_ratio = float(config.get("surrender_hull_ratio", 0.25))
	u.hyper_escape_seconds = float(config.get("hyper_escape_seconds", 900.0))
	u.strike_missile_data = config.get("strike_missile_data", null)
	u.cm_missile_data = config.get("cm_missile_data", null)
	if u.strike_missile_data != null and u.strike_missile_data.get("max_range_lm") != null:
		u.strike_range_lm = float(config.get("strike_range_lm", u.strike_missile_data.max_range_lm))
	if u.ai_behavior == AIBehavior.STATIONARY_DEFENSE:
		u.can_hyper = false
		u.max_acceleration_mps2 = 0.0
	return u


func is_alive() -> bool:
	return status == Status.ACTIVE or status == Status.DISENGAGING


func is_neutralized() -> bool:
	return status == Status.DESTROYED or status == Status.SURRENDERED or status == Status.HYPERED_OUT


func is_drive_online() -> bool:
	return drive_state == DriveState.ONLINE


func is_drive_emitting() -> bool:
	return drive_state != DriveState.OFFLINE


func get_drive_state_name() -> String:
	match drive_state:
		DriveState.OFFLINE: return "OFFLINE"
		DriveState.SPINNING_UP: return "SPINNING_UP"
		DriveState.ONLINE: return "ONLINE"
	return "UNKNOWN"


func get_effective_sensor_strength() -> float:
	return sensor_strength_active if sensor_mode == SensorMode.ACTIVE else sensor_strength_passive


func get_effective_pd_probability(extra_screen_bonus: float = 0.0) -> float:
	var decoy_bonus: float = 0.25 if ew_decoy_active_remaining > 0.0 else 0.0
	var posture_bonus: float = 0.22 if (power_posture == PowerPosture.BRACE_PD and not reactor_overheated) else 0.0
	return clampf(base_pd_probability + extra_screen_bonus + decoy_bonus + posture_bonus, 0.0, 0.94)


func is_rolling() -> bool:
	return roll_remaining_s > 0.0


func get_effective_max_acceleration() -> float:
	var mult: float = 1.35 if (power_posture == PowerPosture.FLANK_BURN and not reactor_overheated) else 1.0
	return max_acceleration_mps2 * mult


func get_effective_max_speed() -> float:
	var mult: float = 1.25 if (power_posture == PowerPosture.FLANK_BURN and not reactor_overheated) else 1.0
	return max_speed_mps * mult


func get_power_posture_name() -> String:
	match power_posture:
		PowerPosture.BRACE_PD:
			return "BRACE / PD"
		PowerPosture.FLANK_BURN:
			return "FLANK BURN"
	return "BALANCED"


func get_escort_stance_name() -> String:
	match escort_stance:
		EscortStance.FORWARD_PICKET:
			return "PICKET"
		EscortStance.FLANK_HAMMER:
			return "FLANK"
	return "SCREEN"


func is_broadside_unmasked() -> bool:
	if ai_behavior != AIBehavior.PLAYER_CONTROLLED:
		return true
	return presented_aspect == Aspect.PORT or presented_aspect == Aspect.STARBOARD


func get_active_strike_tubes() -> int:
	return maxi(0, strike_tubes - strike_tubes_damaged)


func can_fire_strike(sim_time: float) -> bool:
	return (
		is_alive()
		and not is_rolling()
		and get_active_strike_tubes() > 0
		and strike_salvos_remaining > 0
		and (strike_reload_ready_time < 0.0 or sim_time >= strike_reload_ready_time - 1.0e-6)
	)


func can_fire_cm(sim_time: float) -> bool:
	return (
		is_alive()
		and cm_tubes > 0
		and cm_salvos_remaining > 0
		and (cm_reload_ready_time < 0.0 or sim_time >= cm_reload_ready_time - 1.0e-6)
	)


func apply_damage(raw_damage: float, rng: RandomNumberGenerator, armor_penetration: float = 0.0, throat_hit: bool = false) -> Dictionary:
	# Layered Sidewall Aspect -> Armor -> Hull & Subsystems
	var sidewall_absorbed: float = 0.0
	var hull_damage: float = 0.0
	var damaged_subsys: String = ""
	var effective_armor: float = clampf(armor_rating * (1.0 - clampf(armor_penetration, 0.0, 1.0)), 0.0, 0.75)
	var sw_mitigation: float = 0.75 if (power_posture == PowerPosture.BRACE_PD and not reactor_overheated) else 1.0

	if throat_hit:
		# Bow/Stern throat strike bypasses sidewalls completely for heavy internal damage!
		hull_damage = raw_damage * 1.45 * (1.0 - effective_armor * 0.5)
	elif presented_aspect == Aspect.PORT and port_sidewall_hp > 0.0:
		var scaled_raw: float = raw_damage * sw_mitigation
		sidewall_absorbed = minf(port_sidewall_hp, scaled_raw)
		port_sidewall_hp = maxf(0.0, port_sidewall_hp - sidewall_absorbed)
		hull_damage = (scaled_raw - sidewall_absorbed) * (1.0 - effective_armor)
	elif presented_aspect == Aspect.STARBOARD and starboard_sidewall_hp > 0.0:
		var scaled_raw: float = raw_damage * sw_mitigation
		sidewall_absorbed = minf(starboard_sidewall_hp, scaled_raw)
		starboard_sidewall_hp = maxf(0.0, starboard_sidewall_hp - sidewall_absorbed)
		hull_damage = (scaled_raw - sidewall_absorbed) * (1.0 - effective_armor)
	else:
		# Unshielded FORE/AFT throat or collapsed sidewall -> direct armor-mitigated hull hit!
		hull_damage = raw_damage * (1.0 - effective_armor)

	var tubes_damaged_now: int = 0
	if hull_damage > 0.0:
		hull_hp = maxf(0.0, hull_hp - hull_damage)
		if rng != null and hull_damage >= 10.0:
			var roll: float = rng.randf()
			if roll < 0.5:
				subsys_reactor_hp = maxf(20.0, subsys_reactor_hp - hull_damage * 0.45)
				damaged_subsys = "reactor"
			else:
				subsys_fire_control_hp = maxf(20.0, subsys_fire_control_hp - hull_damage * 0.45)
				damaged_subsys = "fire_control"
			# Sidewall breach / penetrating hull hit can knock missile launch tubes out of order
			if get_active_strike_tubes() > 0 and rng.randf() < 0.45:
				var knocked: int = mini(get_active_strike_tubes(), 2 if hull_damage >= 35.0 else 1)
				strike_tubes_damaged += knocked
				tubes_damaged_now = knocked

	if hull_hp <= 0.0:
		status = Status.DESTROYED

	return {
		"sidewall_absorbed": sidewall_absorbed,
		"hull_damage": hull_damage,
		"damaged_subsys": damaged_subsys,
		"tubes_damaged": tubes_damaged_now,
		"active_strike_tubes": get_active_strike_tubes(),
		"destroyed": status == Status.DESTROYED
	}


func get_iff_name() -> String:
	match iff:
		IFF.FRIENDLY:
			return "FRIENDLY"
		IFF.NEUTRAL:
			return "NEUTRAL"
		IFF.CIVILIAN:
			return "CIVILIAN"
		IFF.HOSTILE:
			return "HOSTILE"
	return "UNKNOWN"


func get_status_name() -> String:
	match status:
		Status.ACTIVE:
			return "ACTIVE"
		Status.DISENGAGING:
			return "DISENGAGING"
		Status.SURRENDERED:
			return "SURRENDERED"
		Status.DESTROYED:
			return "DESTROYED"
		Status.HYPERED_OUT:
			return "HYPERED_OUT"
	return "ACTIVE"
