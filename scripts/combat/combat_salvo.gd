class_name CombatSalvo
extends RefCounted

# Universal missile salvo for Aegis of the Starlight:
# Handles ANY friendly or hostile strike salvo OR counter-missile intercept salvo.

enum Kind {
	STRIKE,
	COUNTER_MISSILE
}

enum FlightProfile {
	SPRINT,
	COLD_COAST,
	FEINT
}

enum MissileStatus {
	IN_FLIGHT,
	INTERCEPTED,
	PD_KILLED,
	IMPACTED,
	MISSED,
	EXPIRED
}

var salvo_id: String = ""
var launcher_id: String = ""
var faction_id: String = ""
var is_friendly: bool = true
var kind: int = Kind.STRIKE
var target_unit_id: String = ""
var target_salvo_id: String = ""
var missile_data: Resource = null
var launch_time: float = 0.0
var report_time: float = 0.0
var hit_probability: float = 0.75
var is_tot: bool = false
var tot_group_id: String = ""
var flight_profile: int = FlightProfile.SPRINT
var is_feint: bool = false
var coast_reveal_range_lm: float = 1.15
var revealed_terminal: bool = true
var origin_m: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])
var total_sw_dmg: float = 0.0
var total_hull_dmg: float = 0.0
var target_sw_collapsed: bool = false
var resolved_logged: bool = false

# Array of per-missile Dictionaries:
# {id, status, target_missile_id, damage, speed_mps, pn_nav, max_lat_accel, launch_m, target_m, eta_time, max_flight_end}
var missiles: Array[Dictionary] = []


func get_active_missiles() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m in missiles:
		if int(m["status"]) == MissileStatus.IN_FLIGHT:
			out.append(m)
	return out


func is_active() -> bool:
	for m in missiles:
		if int(m["status"]) == MissileStatus.IN_FLIGHT:
			return true
	return false


func is_reported(sim_time: float) -> bool:
	return sim_time >= report_time - 1.0e-6


func get_kind_name() -> String:
	return "COUNTER_MISSILE" if kind == Kind.COUNTER_MISSILE else "STRIKE"


func get_profile_name() -> String:
	match flight_profile:
		FlightProfile.COLD_COAST:
			return "COLD COAST"
		FlightProfile.FEINT:
			return "FEINT"
	return "SPRINT"


func get_counts() -> Dictionary:
	var active_n: int = 0
	var intercepted_n: int = 0
	var pd_n: int = 0
	var impacted_n: int = 0
	var missed_n: int = 0
	for m in missiles:
		match int(m["status"]):
			MissileStatus.IN_FLIGHT:
				active_n += 1
			MissileStatus.INTERCEPTED:
				intercepted_n += 1
			MissileStatus.PD_KILLED:
				pd_n += 1
			MissileStatus.IMPACTED:
				impacted_n += 1
			MissileStatus.MISSED, MissileStatus.EXPIRED:
				missed_n += 1
	return {
		"total": missiles.size(),
		"active": active_n,
		"intercepted": intercepted_n,
		"pd_killed": pd_n,
		"impacted": impacted_n,
		"missed": missed_n
	}
