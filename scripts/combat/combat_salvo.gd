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
var has_ew_decoys: bool = false
var ew_decoy_count: int = 0
var ew_ghost_multiplier: int = 4
var ew_confusion_bonus: float = 0.0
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


func get_active_ew_decoy_count() -> int:
	var n: int = 0
	for m in missiles:
		if int(m["status"]) == MissileStatus.IN_FLIGHT and bool(m.get("is_ew_decoy", false)):
			n += 1
	return n


func get_active_real_missile_count() -> int:
	var n: int = 0
	for m in missiles:
		if int(m["status"]) == MissileStatus.IN_FLIGHT and not bool(m.get("is_ew_decoy", false)):
			n += 1
	return n


func get_apparent_signature_count() -> int:
	var real_n: int = get_active_real_missile_count()
	var ew_n: int = get_active_ew_decoy_count()
	return real_n + ew_n * maxi(1, ew_ghost_multiplier)


func get_active_ew_confusion() -> float:
	if not has_ew_decoys or ew_confusion_bonus <= 0.0 or ew_decoy_count <= 0:
		return 0.0
	var active_ew: int = get_active_ew_decoy_count()
	if active_ew <= 0:
		return 0.0
	var ratio: float = clampf(float(active_ew) / float(ew_decoy_count), 0.0, 1.0)
	return clampf(ew_confusion_bonus * (0.35 + 0.65 * ratio), 0.0, 0.55)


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
