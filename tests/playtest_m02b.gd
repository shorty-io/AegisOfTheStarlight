extends Node

# Automated visual playtest harness for Mission 02B (Ghost Trail).
# Runs the real Bridge UI + CombatEngine + 3D Action Window with a scripted "competent player"
# and captures Holotank + 3D screenshots at key moments for review.

const OUT_DIR: String = "C:/Users/Walter/.gemini/antigravity/brain/e43161e5-48a6-4c2e-a383-2a8731a6fbda/scratch/playtest_m02b"
const MAX_REAL_SECONDS: float = 480.0
const SHOT_INTERVAL: float = 25.0

var bridge: Node = null
var _t: float = 0.0
var _shot_t: float = 0.0
var _shot_idx: int = 0
var _ev_idx: int = 0
var _phase_intercept_set: bool = false
var _broadside_course_set: bool = false
var _finished: bool = false
var _finish_t: float = -1.0
var _log: Array[String] = []
var _flag_min_hull: float = 100.0
var _flag_min_sw: float = 110.0
var _orders: Dictionary = {"strike": 0, "tot": 0, "escort": 0, "cm": 0, "scan": 0, "board": 0, "boost": 0, "dc": 0}


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var camp: Node = get_node_or_null("/root/CampaignState")
	if camp != null:
		camp.save_enabled = false
		camp.active_mission_id = "mission_02b"
	var packed: PackedScene = load("res://scenes/bridge_ui_mockup.tscn")
	bridge = packed.instantiate()
	add_child(bridge)
	await get_tree().process_frame
	await get_tree().process_frame
	bridge._begin_mission()
	bridge._set_speed("20x")
	_note("PLAYTEST START  ·  mission=%s" % str(bridge._combat_controller.mission_id))


func _note(s: String) -> void:
	var ctrl = bridge._combat_controller if bridge != null else null
	var ts: String = ""
	if ctrl != null:
		var st: int = int(ctrl.engine.sim_time)
		ts = "[T+%02d:%02d] " % [st / 60, st % 60]
	var line: String = ts + s
	_log.append(line)
	print("PLAYTEST ", line)


func _shot(tag: String) -> void:
	_shot_idx += 1
	var base: String = "%s/%02d_%s" % [OUT_DIR, _shot_idx, tag]
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		img.save_jpg(base + "_bridge.jpg", 0.85)
	var aw: Window = bridge._action_window
	if aw != null and aw.visible:
		var img3: Image = aw.get_texture().get_image()
		if img3 != null:
			img3.save_jpg(base + "_3d.jpg", 0.85)
	_note("SCREENSHOT %02d (%s)" % [_shot_idx, tag])


func _process(delta: float) -> void:
	if bridge == null or bridge._combat_controller == null:
		return
	_t += delta
	_shot_t += delta
	var ctrl = bridge._combat_controller
	var eng = ctrl.engine

	# Scan new engine events for key moments
	while _ev_idx < eng.event_log.size():
		var ev: Dictionary = eng.event_log[_ev_idx]
		_ev_idx += 1
		var et: String = str(ev.get("type", ""))
		var d: Dictionary = ev.get("data", {})
		if et in ["TRANSPONDER_UNMASKED", "AMBUSH_REVEALED", "UNIT_DESTROYED", "UNIT_SURRENDERED", "BOARDING_COMPLETE", "WEDGE_DETECTED", "CONTACT_DETECTED", "UNIT_HYPERED_OUT", "UNIT_DISENGAGING", "HYPER_SPOOLING", "MAGAZINES_DRY", "INTERCEPT_TARGET_LOST"]:
			_note("EVENT %s %s" % [et, JSON.stringify(d)])
			if et in ["TRANSPONDER_UNMASKED", "AMBUSH_REVEALED", "UNIT_DESTROYED", "UNIT_SURRENDERED", "BOARDING_COMPLETE"]:
				call_deferred("_shot", et.to_lower())
		elif et == "STRIKE_SALVO_RESOLVED":
			_note("SALVO %s friendly=%s tgt=%s imp=%d pd=%d cm=%d sw-%.0f hull-%.0f" % [d.get("salvo_id", ""), str(d.get("is_friendly", false)), d.get("target_id", ""), int(d.get("impacted", 0)), int(d.get("pd_killed", 0)), int(d.get("intercepted", 0)), float(d.get("total_sw_dmg", 0.0)), float(d.get("total_hull_dmg", 0.0))])

	var flag = eng.get_unit(ctrl.flagship_id)
	if flag != null:
		_flag_min_hull = minf(_flag_min_hull, flag.hull_hp)
		_flag_min_sw = minf(_flag_min_sw, minf(flag.port_sidewall_hp, flag.starboard_sidewall_hp) if flag.presented_aspect in [1, 2] else 0.0)

	if ctrl.outcome != "IN_PROGRESS":
		if not _finished:
			_finished = true
			_finish_t = _t
			_note("OUTCOME %s — %s" % [ctrl.outcome, ctrl.outcome_reason])
			call_deferred("_shot", "outcome")
		elif _t - _finish_t > 6.0:
			_finalize()
		return

	if _shot_t >= SHOT_INTERVAL:
		_shot_t = 0.0
		_shot("periodic")

	if _t >= MAX_REAL_SECONDS:
		_note("TIMEOUT — mission still in progress")
		_shot("timeout")
		_finalize()
		return

	_play_turn(ctrl, eng, flag)


func _play_turn(ctrl, eng, flag) -> void:
	if flag == null or not flag.is_alive():
		return
	var qship = eng.get_unit("qship")

	# 1. Approach & transponder scan
	if qship != null and qship.is_alive() and not qship.unmasked:
		if not _phase_intercept_set:
			ctrl.select_contact("qship")
			bridge._select_contact("qship")
			ctrl.issue_intercept("qship", "FLANK_INTERCEPT")
			_phase_intercept_set = true
			_note("ORDER: Direct intercept toward Convoy Gamma (unknown Q-Ship)")
		var sres: Dictionary = ctrl.issue_transponder_scan("qship")
		if sres.get("ok", false):
			_orders["scan"] += 1
			_note("ORDER: Transponder scan -> unmasked=%s" % str(sres.get("unmasked", false)))
		return

	# 2. Combat posture after unmask (roll PORT once; later rolls are handled by Engineering logic below)
	if not _broadside_course_set and qship != null and qship.is_alive():
		ctrl.issue_aspect(1)
		ctrl.issue_intercept("qship", "BROADSIDE_CLOSURE")
		_broadside_course_set = true
		_note("ORDER: Oblique broadside intercept on Q-Ship, PORT sidewall presented")

	# Pick targets
	var hostiles: Array = []
	for uid in eng.units:
		var u = eng.units[uid]
		if u.iff == 3 and u.is_alive() and u.visible_on_sensors:
			hostiles.append(u)
	var primary = null
	if qship != null and qship.is_alive():
		primary = qship
	var nearest_dd = null
	var best_d: float = INF
	for h in hostiles:
		var dd: float = eng.distance_lm(flag.unit_id, h.unit_id)
		if h.hull_class == "DD" and dd < best_d:
			best_d = dd
			nearest_dd = h
	if primary == null:
		var best_any: float = INF
		for h in hostiles:
			var da: float = eng.distance_lm(flag.unit_id, h.unit_id)
			if da < best_any:
				best_any = da
				primary = h
	if primary != null and ctrl.selected_contact_id != primary.unit_id and not str(ctrl.selected_contact_id).begins_with("salvo:"):
		bridge._select_contact(primary.unit_id)

	# 3. Flagship broadside (ToT when 2+ salvos remain)
	if primary != null and flag.can_fire_strike(eng.sim_time):
		var use_tot: bool = flag.strike_salvos_remaining >= 2
		var r: Dictionary = ctrl.issue_strike(primary.unit_id, "", use_tot)
		if r.get("ok", false):
			_orders["tot" if use_tot else "strike"] += 1
			_note("ORDER: Warspite %s -> %s" % ["ToT" if use_tot else "broadside", primary.unit_id])

	# 4. Escort strike on nearest destroyer (or primary)
	var esc_tgt = nearest_dd if nearest_dd != null else primary
	if esc_tgt != null and _salvos_on(eng, esc_tgt.unit_id) < 2:
		var er: Dictionary = ctrl.issue_strike(esc_tgt.unit_id, "escort", false)
		if er.get("ok", false):
			_orders["escort"] += 1
			_note("ORDER: Escort strike -> %s" % esc_tgt.unit_id)

	# 5. Counter-missiles on unengaged inbound salvos inside 0.45 - 3.2 lm
	for s in eng.salvos:
		if s.is_friendly or s.kind != 0 or not s.is_active() or not s.is_reported(eng.sim_time):
			continue
		if eng.has_active_cm_against(s.salvo_id, true):
			continue
		var sd: float = eng.salvo_distance_to_unit_lm(s, flag.unit_id)
		if sd >= 0.45 and sd <= 3.2:
			var cr: Dictionary = ctrl.issue_counter_missile(s.salvo_id)
			if cr.get("ok", false):
				_orders["cm"] += 1
				_note("ORDER: Counter-missile -> %s (%.2f lm)" % [s.salvo_id, sd])

	# 6. Engineering
	var sw_now: float = flag.port_sidewall_hp if flag.presented_aspect == 1 else flag.starboard_sidewall_hp
	if sw_now < flag.max_sidewall_hp * 0.40:
		var br: Dictionary = ctrl.issue_sidewall_boost()
		if br.get("ok", false):
			_orders["boost"] += 1
			_note("ORDER: Sidewall capacitor boost")
	if (flag.hull_hp < flag.max_hull_hp * 0.90 or sw_now <= 0.0) and not ctrl.eng_dc_active:
		ctrl.toggle_damage_control()
		_orders["dc"] += 1
		_note("ORDER: Damage control dispatched")
	var other_sw: float = flag.starboard_sidewall_hp if flag.presented_aspect == 1 else flag.port_sidewall_hp
	if sw_now < flag.max_sidewall_hp * 0.25 and other_sw > flag.max_sidewall_hp * 0.5 and flag.presented_aspect in [1, 2]:
		var new_aspect: int = 2 if flag.presented_aspect == 1 else 1
		ctrl.issue_aspect(new_aspect)
		_note("ORDER: Roll to %s sidewall (%.0f HP)" % ["STARBOARD" if new_aspect == 2 else "PORT", other_sw])

	# 7. Marine boarding
	if ctrl.can_dispatch_marines():
		var mr: Dictionary = ctrl.issue_marine_boarding()
		if mr.get("ok", false):
			_orders["board"] += 1
			_note("ORDER: Marine boarding -> %s" % str(mr.get("target_id", "")))

	# 8. Magazines dry: close to energy range on the nearest live hostile
	var f_salvos: int = 0
	for fid in eng.units:
		var fu = eng.units[fid]
		if fu.iff == 0 and fu.is_alive():
			f_salvos += fu.strike_salvos_remaining
	if f_salvos <= 0 and not hostiles.is_empty():
		var close_tgt = null
		var cd: float = INF
		for h2 in hostiles:
			var d2: float = eng.distance_lm(flag.unit_id, h2.unit_id)
			if d2 < cd:
				cd = d2
				close_tgt = h2
		if close_tgt != null and flag.intercept_target_id != close_tgt.unit_id:
			ctrl.issue_intercept(close_tgt.unit_id, "FLANK_INTERCEPT")
			_note("ORDER: Magazines dry — closing to energy range on %s (%.2f lm)" % [close_tgt.unit_id, cd])


func _salvos_on(eng, target_id: String) -> int:
	var n: int = 0
	for s in eng.salvos:
		if s.is_friendly and s.kind == 0 and s.is_active() and s.target_unit_id == target_id:
			n += 1
	return n


func _finalize() -> void:
	var ctrl = bridge._combat_controller
	var eng = ctrl.engine
	_note("SUMMARY outcome=%s sim_time=%ds real_time=%.0fs" % [ctrl.outcome, int(eng.sim_time), _t])
	_note("SUMMARY flagship min hull=%.0f / min presented SW=%.0f" % [_flag_min_hull, _flag_min_sw])
	_note("SUMMARY orders=%s" % JSON.stringify(_orders))
	for uid in eng.units:
		var u = eng.units[uid]
		_note("  UNIT %-14s %-10s %-11s hull %.0f/%.0f  SW %.0f/%.0f  salvos %d/%d  cm %d/%d" % [uid, u.get_iff_name(), u.get_status_name(), u.hull_hp, u.max_hull_hp, u.port_sidewall_hp, u.starboard_sidewall_hp, u.strike_salvos_remaining, u.strike_salvos_max, u.cm_salvos_remaining, u.cm_salvos_max])
	var f: FileAccess = FileAccess.open(OUT_DIR + "/playtest_log.txt", FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(_log))
		f.close()
	get_tree().quit()
