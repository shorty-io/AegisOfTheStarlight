extends RefCounted

# Lightweight bridge-crew session state for the live CombatEngine bridge.
# Replaces the parts of the legacy Mission01BridgeState that the bridge UI
# still genuinely needs (alert posture, auto-pause preference, bridge CIC
# callout log). All tactical/simulation state lives in CombatBridgeController.

const CIC_LOG_LIMIT: int = 60

var battle_stations: bool = false
var auto_pause_on_salvo_warning: bool = true
var cic_log: Array[Dictionary] = []


func is_battle_stations() -> bool:
	return battle_stations


func toggle_alert_state() -> bool:
	battle_stations = not battle_stations
	return battle_stations


func toggle_auto_pause_on_salvo_warning() -> bool:
	auto_pause_on_salvo_warning = not auto_pause_on_salvo_warning
	return auto_pause_on_salvo_warning


func add_cic_log(station: String, message: String, level: String = "INFO", sim_time_seconds: float = 0.0) -> void:
	var t: int = int(maxf(0.0, sim_time_seconds))
	var mins: int = int(floor(float(t) / 60.0))
	var secs: int = t % 60
	cic_log.append({
		"time_str": "%02d:%02d" % [mins, secs],
		"station": station,
		"message": message,
		"level": level
	})
	if cic_log.size() > CIC_LOG_LIMIT:
		cic_log.pop_front()


func reset() -> void:
	battle_stations = false
	cic_log.clear()
