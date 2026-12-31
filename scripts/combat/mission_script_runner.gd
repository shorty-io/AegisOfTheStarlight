extends RefCounted

# Data-driven mission trigger/action runner (owned by CombatBridgeController).
#
# Triggers live in `MissionScenario.triggers` as Dictionaries:
#   {
#     "id": "m06_wave_1",            # unique id (defaults to "trigger_<index>")
#     "once": true,                  # default true; false = re-fires whenever conditions hold
#     "requires_flags": ["a"],       # all must be set (String or Array)
#     "forbids_flags": ["b"],        # none may be set (String or Array)
#     # --- Conditions (all present conditions must hold) ---
#     "on_event": "UNIT_DESTROYED",  # evaluated per engine event instead of per tick
#     "event_match": {"unit_id": "x"},   # equality match on event["data"]
#     "time_gte": 65.0,              # engine.sim_time >= value
#     "unit_status": {"unit_id": "x", "status": "DESTROYED"},  # Status name, or ALIVE / NEUTRALIZED
#     "units_neutralized": ["x", "y"],   # every listed unit exists and is neutralized
#     "distance_lt": {"a": "x", "b": "y" | Vector2, "lm": 0.5},   # strict <
#     "distance_lte": {"a": "x", "b": "y" | Vector2, "lm": 0.5},  # <=
#     "flag_set": "f" | ["f", "g"],
#     "not": {<conditions>},         # negates a nested condition block
#     # --- Actions (executed in order) ---
#     "actions": [ {"type": "...", ...}, ... ]
#   }
# Every action may carry an optional "when": {<conditions>} guard evaluated at execution time.
# Unit id fields accept "$flagship" for the scenario flagship.
#
# Legacy shape {"on_event": E, "action": "ALERT_FACTION", "faction_id": F, "reason": R}
# is still accepted and normalized to an `alert_faction` action.

const CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
const ShipDataRef = preload("res://scripts/resources/ship_data.gd")

const FLAGSHIP_TOKEN: String = "$flagship"

const META_KEYS: Array[String] = [
	"id", "once", "requires_flags", "forbids_flags", "actions", "comment", "description",
	# legacy single-action shape
	"action", "faction_id", "reason"
]

const CONDITION_KEYS: Array[String] = [
	"on_event", "event_match", "time_gte", "unit_status", "units_neutralized",
	"distance_lt", "distance_lte", "flag_set", "not"
]

const UNIT_LIST_PARAMS: Array[String] = [
	"units", "all_hostiles", "alert", "drive_online", "visible", "unmask",
	"fire_delay", "fire_delay_by_unit", "fire_delay_default"
]

const ACTION_PARAMS: Dictionary = {
	"alert_faction": ["faction_id", "reason"],
	"reveal_units": UNIT_LIST_PARAMS,
	"alert_units": UNIT_LIST_PARAMS,
	"log_event": ["event", "data"],
	"cic_log": ["text", "log_type"],
	"spawn_unit": [
		"unit_id", "ship_key", "config", "strike_missile_id", "pos_lm", "anchor",
		"offset_lm", "vel_c", "accel_mps2", "skip_if_exists"
	],
	"set_flag": ["flag", "value"],
	"clear_flag": ["flag"],
	"set_outcome": ["outcome", "reason"],
	"destroy_unit": ["unit", "killer_id", "weapon", "target_friendly"],
	"set_waypoint": ["unit", "pos_lm"],
	"stop_unit": ["unit", "clear_waypoint"],
	"set_unit_status": ["unit", "status"],
	"order_strike": ["launcher", "target", "allow_roe_violation", "immediate_report"]
}

const ACTION_COMMON_KEYS: Array[String] = ["type", "when", "comment"]

var mission_flags: Dictionary = {}
var fired_trigger_ids: Dictionary = {}
var scenario = null
var _triggers: Array = []
var _ship_catalog = null


func load_scenario(p_scenario, validate: bool = true) -> void:
	scenario = p_scenario
	_triggers.clear()
	if p_scenario == null:
		return
	var idx: int = 0
	for raw in p_scenario.triggers:
		if raw is Dictionary:
			_triggers.append(normalize_trigger(raw, idx))
		idx += 1
	if validate:
		validate_scenario(p_scenario)


static func normalize_trigger(raw: Dictionary, idx: int = 0) -> Dictionary:
	var t: Dictionary = raw.duplicate(true)
	if str(t.get("id", "")).is_empty():
		t["id"] = "trigger_%d" % idx
	if not t.has("actions"):
		var acts: Array = []
		var legacy: String = str(t.get("action", ""))
		if legacy == "ALERT_FACTION":
			acts.append({
				"type": "alert_faction",
				"faction_id": str(t.get("faction_id", "")),
				"reason": str(t.get("reason", ""))
			})
		elif not legacy.is_empty():
			var a: Dictionary = {"type": legacy.to_lower()}
			for k in t:
				if not META_KEYS.has(k) and not CONDITION_KEYS.has(k):
					a[k] = t[k]
			acts.append(a)
		t["actions"] = acts
	return t


# --- Flags --------------------------------------------------------------------

func has_flag(flag_name: String) -> bool:
	return bool(mission_flags.get(flag_name, false))


func set_flag(flag_name: String, value: bool = true) -> void:
	if value:
		mission_flags[flag_name] = true
	else:
		mission_flags.erase(flag_name)


func has_fired(trigger_id: String) -> bool:
	return fired_trigger_ids.has(trigger_id)


# --- Evaluation entry points --------------------------------------------------

func process_event(ctrl, ev: Dictionary) -> void:
	var etype: String = str(ev.get("type", ""))
	for trig in _triggers:
		if not trig.has("on_event") or str(trig["on_event"]) != etype:
			continue
		_try_fire(ctrl, trig, ev)


func process_tick(ctrl) -> void:
	for trig in _triggers:
		if trig.has("on_event"):
			continue
		_try_fire(ctrl, trig, {})


func _try_fire(ctrl, trig: Dictionary, ev: Dictionary) -> bool:
	var tid: String = str(trig["id"])
	var once: bool = bool(trig.get("once", true))
	if once and fired_trigger_ids.has(tid):
		return false
	for f in _as_array(trig.get("requires_flags", [])):
		if not has_flag(str(f)):
			return false
	for f in _as_array(trig.get("forbids_flags", [])):
		if has_flag(str(f)):
			return false
	if not check_conditions(ctrl, trig, ev):
		return false
	fired_trigger_ids[tid] = true
	for act in trig.get("actions", []):
		if act is Dictionary:
			execute_action(ctrl, act, ev)
	return true


# --- Conditions ---------------------------------------------------------------

func check_conditions(ctrl, cond: Dictionary, ev: Dictionary = {}) -> bool:
	var engine = ctrl.engine
	if cond.has("on_event") and not ev.is_empty():
		if str(ev.get("type", "")) != str(cond["on_event"]):
			return false
	if cond.has("event_match"):
		var data: Dictionary = ev.get("data", {}) if ev.get("data", {}) is Dictionary else {}
		var em: Dictionary = cond["event_match"]
		for k in em:
			if not data.has(k):
				return false
			var dv = data[k]
			var mv = em[k]
			if typeof(dv) == typeof(mv):
				if dv != mv:
					return false
			elif str(dv) != str(mv):
				return false
	if cond.has("time_gte"):
		if engine.sim_time < float(cond["time_gte"]):
			return false
	if cond.has("unit_status"):
		var us: Dictionary = cond["unit_status"]
		var u = engine.get_unit(_resolve_unit_id(ctrl, us.get("unit_id", us.get("unit", ""))))
		if u == null or not _unit_has_status(u, str(us.get("status", "DESTROYED"))):
			return false
	if cond.has("units_neutralized"):
		for uid in _as_array(cond["units_neutralized"]):
			var un = engine.get_unit(_resolve_unit_id(ctrl, uid))
			if un == null or not un.is_neutralized():
				return false
	if cond.has("distance_lt"):
		if not _check_distance(ctrl, cond["distance_lt"], false):
			return false
	if cond.has("distance_lte"):
		if not _check_distance(ctrl, cond["distance_lte"], true):
			return false
	if cond.has("flag_set"):
		for f in _as_array(cond["flag_set"]):
			if not has_flag(str(f)):
				return false
	if cond.has("not"):
		var inner = cond["not"]
		if inner is Dictionary and check_conditions(ctrl, inner, ev):
			return false
	return true


func _unit_has_status(u, status_name: String) -> bool:
	match status_name.to_upper():
		"ALIVE":
			return u.is_alive()
		"NEUTRALIZED":
			return u.is_neutralized()
		_:
			var key: String = status_name.to_upper()
			if CombatUnitRef.Status.has(key):
				return u.status == int(CombatUnitRef.Status[key])
	return false


func _check_distance(ctrl, spec: Dictionary, inclusive: bool) -> bool:
	var pa = _resolve_point(ctrl, spec.get("a", null))
	var pb = _resolve_point(ctrl, spec.get("b", null))
	if pa == null or pb == null:
		return false
	var d: float = (pa as Vector2).distance_to(pb as Vector2)
	var lim: float = float(spec.get("lm", 0.0))
	return d <= lim if inclusive else d < lim


# Returns Vector2 world position (lm) or null when the unit is missing / not alive.
func _resolve_point(ctrl, ref):
	if ref is Vector2:
		return ref
	if ref == null:
		return null
	var uid: String = _resolve_unit_id(ctrl, ref)
	var u = ctrl.engine.get_unit(uid)
	if u == null or not u.is_alive():
		return null
	return ctrl.engine.get_unit_position_lm(uid)


func _resolve_unit_id(ctrl, ref) -> String:
	var s: String = str(ref)
	if s == FLAGSHIP_TOKEN:
		return str(ctrl.flagship_id)
	return s


# --- Actions ------------------------------------------------------------------

func execute_action(ctrl, act: Dictionary, ev: Dictionary = {}) -> void:
	if act.has("when") and act["when"] is Dictionary:
		if not check_conditions(ctrl, act["when"], ev):
			return
	var engine = ctrl.engine
	var atype: String = str(act.get("type", ""))
	match atype:
		"alert_faction":
			var fid: String = str(act.get("faction_id", ""))
			var reason: String = str(act.get("reason", ""))
			engine.trigger_alert(fid, reason)
			if not reason.is_empty():
				ctrl._cic_log.append({"time": engine.sim_time, "text": "[MISSION] " + reason, "type": "TRIGGER"})
		"reveal_units":
			_apply_unit_activation(ctrl, act, true)
		"alert_units":
			_apply_unit_activation(ctrl, act, false)
		"log_event":
			var payload: Dictionary = {}
			var raw_data = act.get("data", {})
			if raw_data is Dictionary:
				payload = _resolve_data(ctrl, raw_data.duplicate(true))
			engine.log_event(str(act.get("event", "MISSION_EVENT")), payload)
		"cic_log":
			ctrl._cic_log.append({
				"time": engine.sim_time,
				"text": str(act.get("text", "")),
				"type": str(act.get("log_type", "TRIGGER"))
			})
		"spawn_unit":
			_spawn_unit(ctrl, act)
		"set_flag":
			set_flag(str(act.get("flag", "")), bool(act.get("value", true)))
		"clear_flag":
			set_flag(str(act.get("flag", "")), false)
		"set_outcome":
			if ctrl.outcome == "IN_PROGRESS":
				ctrl.outcome = str(act.get("outcome", "VICTORY"))
				ctrl.outcome_reason = str(act.get("reason", ""))
		"destroy_unit":
			var uid_d: String = _resolve_unit_id(ctrl, act.get("unit", ""))
			var ud = engine.get_unit(uid_d)
			if ud != null and ud.is_alive():
				ud.port_sidewall_hp = 0.0
				ud.starboard_sidewall_hp = 0.0
				ud.hull_hp = 0.0
				ud.status = CombatUnitRef.Status.DESTROYED
				engine.set_unit_acceleration(uid_d, PackedFloat64Array([0.0, 0.0]))
				engine.log_event("UNIT_DESTROYED", {
					"unit_id": uid_d,
					"display_name": ud.display_name,
					"killer_id": str(act.get("killer_id", "")),
					"weapon": str(act.get("weapon", "SCRIPTED")),
					"target_friendly": bool(act.get("target_friendly", ud.iff == CombatUnitRef.IFF.FRIENDLY))
				})
		"set_waypoint":
			var uw = engine.get_unit(_resolve_unit_id(ctrl, act.get("unit", "")))
			if uw != null and uw.is_alive():
				var wp: Vector2 = act.get("pos_lm", Vector2.ZERO)
				uw.waypoint_m = PackedFloat64Array([
					wp.x * CombatUnitRef.LIGHT_MINUTE_M,
					wp.y * CombatUnitRef.LIGHT_MINUTE_M
				])
				uw.waypoint_active = true
		"stop_unit":
			var uid_s: String = _resolve_unit_id(ctrl, act.get("unit", ""))
			var us = engine.get_unit(uid_s)
			if us != null:
				if bool(act.get("clear_waypoint", false)):
					us.waypoint_active = false
				engine.set_unit_acceleration(uid_s, PackedFloat64Array([0.0, 0.0]))
		"set_unit_status":
			var ust = engine.get_unit(_resolve_unit_id(ctrl, act.get("unit", "")))
			var st_name: String = str(act.get("status", "")).to_upper()
			if ust != null and CombatUnitRef.Status.has(st_name):
				ust.status = int(CombatUnitRef.Status[st_name])
		"order_strike":
			var l_id: String = _resolve_unit_id(ctrl, act.get("launcher", ""))
			var t_id: String = _resolve_unit_id(ctrl, act.get("target", ""))
			var lu = engine.get_unit(l_id)
			if lu != null and lu.is_alive():
				lu.strike_reload_ready_time = minf(lu.strike_reload_ready_time, engine.sim_time)
				engine.order_strike(
					l_id,
					t_id,
					false,
					bool(act.get("allow_roe_violation", true)),
					0,
					false,
					"",
					bool(act.get("immediate_report", false))
				)
		_:
			push_warning("MissionScriptRunner: unknown action type '%s'" % atype)


func _select_units(ctrl, act: Dictionary) -> Array:
	var engine = ctrl.engine
	var out: Array = []
	if bool(act.get("all_hostiles", false)):
		for uid in engine.units:
			var u = engine.units[uid]
			if u.iff == CombatUnitRef.IFF.HOSTILE:
				out.append(uid)
	for uid2 in _as_array(act.get("units", [])):
		out.append(_resolve_unit_id(ctrl, uid2))
	return out


# reveal_units: ai_alerted + drive ONLINE + visible_on_sensors (defaults true).
# alert_units: same machinery, but only ai_alerted by default.
# Fire delays: fire_delay {base, step, modulo} -> now + base + (idx [% modulo]) * step,
# or per-unit fire_delay_by_unit {id: seconds} with fire_delay_default fallback.
# `idx` counts only living units that were actually activated.
func _apply_unit_activation(ctrl, act: Dictionary, reveal_defaults: bool) -> void:
	var engine = ctrl.engine
	var do_alert: bool = bool(act.get("alert", true))
	var do_drive: bool = bool(act.get("drive_online", reveal_defaults))
	var do_visible: bool = bool(act.get("visible", reveal_defaults))
	var do_unmask: bool = bool(act.get("unmask", false))
	var fd: Dictionary = act.get("fire_delay", {}) if act.get("fire_delay", {}) is Dictionary else {}
	var by_unit: Dictionary = act.get("fire_delay_by_unit", {}) if act.get("fire_delay_by_unit", {}) is Dictionary else {}
	var has_default: bool = act.has("fire_delay_default")
	var idx: int = 0
	for uid in _select_units(ctrl, act):
		var u = engine.get_unit(str(uid))
		if u == null or not u.is_alive():
			continue
		if do_alert:
			u.ai_alerted = true
		if do_drive:
			u.drive_state = CombatUnitRef.DriveState.ONLINE
		if do_visible:
			u.visible_on_sensors = true
		if do_unmask:
			u.unmasked = true
		var delay = null
		if by_unit.has(uid):
			delay = float(by_unit[uid])
		elif not fd.is_empty():
			var mod: int = int(fd.get("modulo", 0))
			var k: int = (idx % mod) if mod > 0 else idx
			delay = float(fd.get("base", 0.0)) + float(k) * float(fd.get("step", 0.0))
		elif has_default:
			delay = float(act["fire_delay_default"])
		if delay != null:
			u.strike_reload_ready_time = engine.sim_time + float(delay)
			u.ai_next_fire_time = engine.sim_time + float(delay)
		idx += 1


func _spawn_unit(ctrl, act: Dictionary) -> void:
	var engine = ctrl.engine
	var r_id: String = str(act.get("unit_id", ""))
	if r_id.is_empty():
		return
	if engine.units.has(r_id):
		return
	if _ship_catalog == null:
		_ship_catalog = ShipDataRef.create_catalog()
	var s_key: String = str(act.get("ship_key", ""))
	var sdata = _ship_catalog.get(s_key, null) if not s_key.is_empty() else null
	var cfg: Dictionary = act.get("config", {}).duplicate(true)
	var u = CombatUnitRef.from_ship_data(r_id, sdata, cfg)
	var smid: String = str(act.get("strike_missile_id", ""))
	if not smid.is_empty() and engine._missile_catalog.has(smid):
		u.strike_missile_data = engine._missile_catalog[smid]
		u.strike_range_lm = float(u.strike_missile_data.max_range_lm)
	var pos: Vector2 = act.get("pos_lm", Vector2.ZERO)
	if act.has("anchor"):
		var anchor_id: String = _resolve_unit_id(ctrl, act["anchor"])
		if engine.units.has(anchor_id):
			pos = engine.get_unit_position_lm(anchor_id) + act.get("offset_lm", Vector2.ZERO)
	engine.add_unit(u, pos, act.get("vel_c", Vector2.ZERO), act.get("accel_mps2", Vector2.ZERO))


# Resolves computed values inside log_event data:
#   {"$unit_name": "id"}     -> unit display_name
#   {"$time_until": seconds} -> maxf(0, seconds - sim_time)
#   {"$flag": "name"}        -> bool mission flag
func _resolve_data(ctrl, data: Dictionary) -> Dictionary:
	for k in data.keys():
		var v = data[k]
		if v is Dictionary:
			if v.has("$unit_name"):
				var u = ctrl.engine.get_unit(_resolve_unit_id(ctrl, v["$unit_name"]))
				data[k] = u.display_name if u != null else str(v["$unit_name"])
			elif v.has("$time_until"):
				data[k] = maxf(0.0, float(v["$time_until"]) - ctrl.engine.sim_time)
			elif v.has("$flag"):
				data[k] = has_flag(str(v["$flag"]))
			else:
				data[k] = _resolve_data(ctrl, v)
	return data


# --- Validation ---------------------------------------------------------------

# Validates triggers of a scenario: unknown trigger keys, unknown action types /
# action params, and unknown unit ids. Each problem is push_warning'ed and returned.
static func validate_scenario(p_scenario) -> Array[String]:
	var warnings: Array[String] = []
	if p_scenario == null:
		return warnings
	var known_units: Dictionary = {FLAGSHIP_TOKEN: true}
	for spec in p_scenario.unit_specs:
		known_units[str(spec.get("unit_id", ""))] = true
	for trig in p_scenario.triggers:
		if not (trig is Dictionary):
			continue
		for act in trig.get("actions", []):
			if act is Dictionary and str(act.get("type", "")) == "spawn_unit":
				known_units[str(act.get("unit_id", ""))] = true
	var idx: int = 0
	for trig in p_scenario.triggers:
		if not (trig is Dictionary):
			warnings.append("trigger #%d is not a Dictionary" % idx)
			idx += 1
			continue
		var tid: String = str(trig.get("id", "trigger_%d" % idx))
		var ctx: String = "%s trigger '%s'" % [str(p_scenario.mission_id), tid]
		for k in trig:
			if not META_KEYS.has(k) and not CONDITION_KEYS.has(k):
				warnings.append("%s: unknown key '%s'" % [ctx, k])
		_validate_conditions(trig, known_units, ctx, warnings)
		if trig.has("action") and not trig.has("actions"):
			if str(trig["action"]) != "ALERT_FACTION" and not ACTION_PARAMS.has(str(trig["action"]).to_lower()):
				warnings.append("%s: unknown legacy action '%s'" % [ctx, str(trig["action"])])
		for act in trig.get("actions", []):
			if not (act is Dictionary):
				warnings.append("%s: action is not a Dictionary" % ctx)
				continue
			var atype: String = str(act.get("type", ""))
			if not ACTION_PARAMS.has(atype):
				warnings.append("%s: unknown action type '%s'" % [ctx, atype])
				continue
			var allowed: Array = ACTION_PARAMS[atype]
			for ak in act:
				if not allowed.has(ak) and not ACTION_COMMON_KEYS.has(ak):
					warnings.append("%s: action '%s' has unknown param '%s'" % [ctx, atype, ak])
			if act.has("when") and act["when"] is Dictionary:
				for wk in act["when"]:
					if not CONDITION_KEYS.has(wk):
						warnings.append("%s: action '%s' when-guard has unknown condition '%s'" % [ctx, atype, wk])
				_validate_conditions(act["when"], known_units, ctx, warnings)
			for uk in ["unit", "anchor"]:
				if act.has(uk):
					_check_unit(act[uk], known_units, ctx, warnings)
			for uid in _as_array(act.get("units", [])):
				_check_unit(uid, known_units, ctx, warnings)
			if act.get("fire_delay_by_unit", null) is Dictionary:
				for uid2 in act["fire_delay_by_unit"]:
					_check_unit(uid2, known_units, ctx, warnings)
			if atype == "log_event" and act.get("data", null) is Dictionary:
				for dk in act["data"]:
					var dv = act["data"][dk]
					if dv is Dictionary and dv.has("$unit_name"):
						_check_unit(dv["$unit_name"], known_units, ctx, warnings)
		idx += 1
	for w in warnings:
		push_warning("MissionScenario validation: " + w)
	return warnings


static func _validate_conditions(cond: Dictionary, known_units: Dictionary, ctx: String, warnings: Array[String]) -> void:
	if cond.has("unit_status") and cond["unit_status"] is Dictionary:
		var us: Dictionary = cond["unit_status"]
		_check_unit(us.get("unit_id", us.get("unit", "")), known_units, ctx, warnings)
		var st: String = str(us.get("status", "DESTROYED")).to_upper()
		if st != "ALIVE" and st != "NEUTRALIZED" and not CombatUnitRef.Status.has(st):
			warnings.append("%s: unknown unit status '%s'" % [ctx, st])
	for uid in _as_array(cond.get("units_neutralized", [])):
		_check_unit(uid, known_units, ctx, warnings)
	for dk in ["distance_lt", "distance_lte"]:
		if cond.has(dk) and cond[dk] is Dictionary:
			for side in ["a", "b"]:
				var ref = cond[dk].get(side, null)
				if ref == null:
					warnings.append("%s: %s missing '%s'" % [ctx, dk, side])
				elif not (ref is Vector2):
					_check_unit(ref, known_units, ctx, warnings)
	if cond.has("not") and cond["not"] is Dictionary:
		for nk in cond["not"]:
			if not CONDITION_KEYS.has(nk):
				warnings.append("%s: 'not' block has unknown condition '%s'" % [ctx, nk])
		_validate_conditions(cond["not"], known_units, ctx, warnings)


static func _check_unit(ref, known_units: Dictionary, ctx: String, warnings: Array[String]) -> void:
	var s: String = str(ref)
	if not known_units.has(s):
		warnings.append("%s: unknown unit id '%s'" % [ctx, s])


static func _as_array(v) -> Array:
	if v is Array:
		return v
	if v is PackedStringArray:
		return Array(v)
	if v == null:
		return []
	var s: String = str(v)
	return [] if s.is_empty() else [s]
