extends Control

const BridgeSession = preload("res://scripts/bridge_session.gd")

# Astrogator course ids (values shared with CombatBridgeController intercept options)
enum InterceptCourse { NONE, FLANK_INTERCEPT, BROADSIDE_CLOSURE, HOLD_COURSE, HYPER_OUT, ORBIT_CALEDON }
# Matches CombatUnit.Aspect
enum PresentedAspect { FORE, PORT, STARBOARD, AFT }
const CinematicActionWindow = preload("res://scripts/cinematic_action_window.gd")
const BridgeAudio = preload("res://scripts/bridge_audio.gd")

const BridgeThemeRef = preload("res://scripts/ui/bridge_theme.gd")
const COLOR_BACKGROUND: Color = BridgeThemeRef.COLOR_BACKGROUND
const COLOR_BACKGROUND_RED: Color = BridgeThemeRef.COLOR_BACKGROUND_RED
const COLOR_PANEL: Color = BridgeThemeRef.COLOR_PANEL
const COLOR_PANEL_RED: Color = BridgeThemeRef.COLOR_PANEL_RED
const COLOR_PANEL_EDGE: Color = BridgeThemeRef.COLOR_PANEL_EDGE
const COLOR_PANEL_EDGE_RED: Color = BridgeThemeRef.COLOR_PANEL_EDGE_RED
const COLOR_TEXT: Color = BridgeThemeRef.COLOR_TEXT
const COLOR_MUTED: Color = BridgeThemeRef.COLOR_MUTED
const COLOR_FRIENDLY: Color = BridgeThemeRef.COLOR_FRIENDLY
const COLOR_GHOST: Color = BridgeThemeRef.COLOR_GHOST
const COLOR_ENEMY: Color = BridgeThemeRef.COLOR_ENEMY
const COLOR_PREDICTION: Color = BridgeThemeRef.COLOR_PREDICTION
const COLOR_ALERT: Color = BridgeThemeRef.COLOR_ALERT

const HolotankView = preload("res://scripts/ui/holotank_view.gd")
const BridgeUIHelpersRef = preload("res://scripts/ui/bridge_ui_helpers.gd")
const TacticalStation = preload("res://scripts/ui/stations/tactical_station.gd")
const EWStation = preload("res://scripts/ui/stations/ew_station.gd")
const AstrogatorStation = preload("res://scripts/ui/stations/astrogator_station.gd")
const FlagCommsStation = preload("res://scripts/ui/stations/flag_comms_station.gd")
const EngineeringStation = preload("res://scripts/ui/stations/engineering_station.gd")

var _alert_state: String = "CRUISE CONDITION"
var _selected_speed: String = "1x"
var _selected_contact: String = ""
var _selected_station: String = "ASTROGATOR"
var _time_multiplier: float = 1.0
var _battle_slowdown_active: bool = false
var _paused: bool = true
var _debrief_shown: bool = false
var _session: BridgeSession
var _contact_buttons: Dictionary = {}
var _speed_buttons: Dictionary = {}
var _station_buttons: Dictionary = {}
var _station_views: Dictionary = {}
var _alert_button: Button
var _pause_button: Button
var _auto_pause_button: Button
var _action_cam_button: Button
var _sfx_button: Button
var _sector_map_button: Button
var _sector_map_overlay: Control
var _sector_map_paused_sim: bool = false
var _main_margin: MarginContainer
var _bridge_shake_timer: float = 0.0
var _bridge_shake_intensity: float = 0.0
var _countdown_last_sec: int = -1
var _brace_voice_fired_wave: bool = false
var _cic_log_button: Button
var _cic_log_panel: PanelContainer
var _cic_log_text: RichTextLabel
var _debrief_header_button: Button
var _debrief_kicker_label: Label
var _action_window: Window
var _audio
var _bridge_bg_rect: ColorRect
var _bridge_panels: Array[PanelContainer] = []
var _red_alert_overlay: ColorRect
var _red_alert_blend: float = 0.0
var _red_alert_theme_applied: float = -1.0
var _sweep_phase: float = 0.0
var _hit_flash: float = 0.0
var _badge_pulse_time: float = 0.0
var _callout_panel: PanelContainer
var _callout_station_label: Label
var _callout_msg_label: Label
var _callout_timer: float = 0.0
var _prev_vox_hull_hp: float = 100.0
var _prev_warspite_hp_sum: float = -1.0
var _combat_controller = null
var _last_inspector_refresh_ms: int = 0
var _contacts_list_box: VBoxContainer
var _engine_cic_seen: int = 0
var _engine_reported_salvos: Dictionary = {}
var _focused_tf_id: String = ""
var _engine_active_course_label: String = ""
var _holotank: HolotankView
var _holotank_heading_label: Label
var _mission_title_label: Label
var _map_mode_button: Button
var _briefing_overlay: Control
var _debriefing_overlay: Control
var _victory_comm_overlay: Control
var _mid_battle_video_overlay: Control
var _mid_battle_video_player: VideoStreamPlayer
var _mid_battle_video_title: Label
var _mid_battle_video_subtitle: Label
var _mid_battle_video_caption: Label
var _mid_battle_video_speaker: Label
var _mid_battle_video_portrait: TextureRect
var _mid_battle_video_status: Label
var _mid_battle_video_paused_sim: bool = false
var _debrief_title_label: Label
var _debrief_body_label: Label
var _mission_clock_label: Label
var _next_event_label: Label
var _contact_count_label: Label
var _sensor_picture_label: Label
var _detail_title: Label
var _detail_range: Label
var _detail_age: Label
var _detail_quality: Label
var _detail_note: Label
var _station_title_label: Label
var _station_subtitle_label: Label
var _order_status: Label
var _prototype_tag_label: Label


func _create_active_scenario():
	var MissionScenarioRef = preload("res://scripts/combat/mission_scenario.gd")
	var camp: Node = get_node_or_null("/root/CampaignState")
	if camp != null and camp.active_mission_id == "mission_09":
		return MissionScenarioRef.create_mission_09(10)
	if camp != null and camp.active_mission_id == "mission_08":
		return MissionScenarioRef.create_mission_08(7)
	if camp != null and camp.active_mission_id == "mission_07":
		return MissionScenarioRef.create_mission_07(8)
	if camp != null and camp.active_mission_id == "mission_06":
		return MissionScenarioRef.create_mission_06(8)
	if camp != null and camp.active_mission_id == "mission_05":
		return MissionScenarioRef.create_mission_05(6 if int(camp.m04_freighters_saved) >= 3 else 4)
	if camp != null and camp.active_mission_id == "mission_04":
		return MissionScenarioRef.create_mission_04(6 if bool(camp.m03_glaive_validated) else 4)
	if camp != null and camp.active_mission_id == "mission_03":
		return MissionScenarioRef.create_mission_03(
			int(camp.m03_glaive_salvo_allocation),
			bool(camp.m02a_hammerfall_intact)
		)
	if camp != null and camp.active_mission_id == "mission_02a":
		return MissionScenarioRef.create_mission_02a(bool(camp.m02b_escaped_warning))
	if camp != null and camp.active_mission_id == "mission_02b":
		return MissionScenarioRef.create_mission_02b()
	return MissionScenarioRef.create_mission_01()


func _ready() -> void:
	_session = BridgeSession.new()
	_selected_contact = ""
	_audio = BridgeAudio.new()
	add_child(_audio)
	get_viewport().gui_embed_subwindows = false
	_build_layout()
	_build_briefing_overlay()
	_build_debriefing_overlay()
	_setup_action_window()
	_reset_immersion_trackers()
	# Live Bridge always runs on the unified CombatEngine via declarative MissionScenario
	load_scenario(_create_active_scenario())
	_sync_all_ui()
	_pause_button.text = "RESUME"


func _reset_immersion_trackers() -> void:
	_prev_vox_hull_hp = 0.0
	_prev_warspite_hp_sum = -1.0 # Re-baselined from the flagship on the first immersion tick
	_countdown_last_sec = -1
	_brace_voice_fired_wave = false
	_bridge_shake_timer = 0.0
	_hit_flash = 0.0
	_callout_timer = 0.0
	if is_instance_valid(_callout_panel):
		_callout_panel.visible = false


func _setup_action_window() -> void:
	_action_window = CinematicActionWindow.new()
	_action_window.close_requested.connect(_on_action_window_closed)
	_action_window.visible = DisplayServer.get_name() != "headless"
	add_child(_action_window)
	_refresh_action_cam_button()


func _toggle_action_window() -> void:
	if _action_window == null:
		return
	_action_window.visible = not _action_window.visible
	if _action_window.visible:
		_action_window.grab_focus()
	_refresh_action_cam_button()


func _on_action_window_closed() -> void:
	if _action_window != null:
		_action_window.visible = false
	_refresh_action_cam_button()


func _refresh_action_cam_button() -> void:
	var is_open: bool = _action_window != null and _action_window.visible
	_action_cam_button.text = "3D CAM: ON" if is_open else "3D CAM: OFF"
	var accent: Color = COLOR_GHOST if is_open else COLOR_PANEL_EDGE
	_action_cam_button.add_theme_stylebox_override(
		"normal",
		_make_style(Color(0.045, 0.085, 0.13), accent, 6, 7)
	)


func _sync_all_ui() -> void:
	_select_contact(_selected_contact)
	_select_station(_selected_station)
	_refresh_alert_button()
	if not _session.is_battle_stations() and _selected_station == "TACTICAL":
		_select_station("ASTROGATOR")
	_refresh_combat_engine_ui()
	_refresh_auto_pause_button()
	_refresh_speed_buttons()
	_refresh_station_buttons()
	_refresh_sfx_button()


func load_scenario(scenario, seed_value: int = 20260301) -> void:
	var CombatBridgeControllerRef = preload("res://scripts/combat/combat_bridge_controller.gd")
	attach_combat_controller(CombatBridgeControllerRef.from_scenario(scenario, seed_value))


func attach_combat_controller(controller) -> void:
	_combat_controller = controller
	_engine_cic_seen = 0
	if _combat_controller == null:
		return
	_debrief_shown = false
	if _debrief_header_button != null:
		_debrief_header_button.visible = false
	if _pause_button != null:
		_pause_button.disabled = false
		_pause_button.text = "RESUME" if _paused else "PAUSE"
	var camp_node: Node = get_node_or_null("/root/CampaignState")
	if camp_node != null and camp_node.has_method("get_commander") and _combat_controller.has_method("apply_commander_profile"):
		_combat_controller.apply_commander_profile(camp_node.get_commander())
	if _action_window != null and _action_window.has_method("bind_combat_engine"):
		_action_window.bind_combat_engine(_combat_controller.engine)
	var pic: Dictionary = _combat_controller.get_bridge_tactical_picture()
	if _holotank != null:
		_holotank.set_tactical_picture(pic)
	if _action_window != null and _action_window.has_method("sync_friendly_visibility"):
		var alive_f: Dictionary = {}
		for u_vis in pic.get("units", []):
			if str(u_vis.get("iff_name", "")) == "FRIENDLY":
				var st_v: String = str(u_vis.get("status_name", "ACTIVE"))
				alive_f[str(u_vis.get("unit_id", ""))] = (st_v == "ACTIVE" or st_v == "DISENGAGING")
		_action_window.sync_friendly_visibility(alive_f)
	if _holotank_heading_label != null:
		var sys_name: String = str(pic.get("star_system", {}).get("system_name", _combat_controller.mission_title)).to_upper()
		_holotank_heading_label.text = "HOLOTANK  /  %s SYSTEM" % sys_name
	if _prototype_tag_label != null:
		_prototype_tag_label.text = "PROTOTYPE  ·  LAYERED DEFENSE  ·  " + _mission_display_tag()
	if _mission_title_label != null:
		_mission_title_label.text = str(_combat_controller.mission_title)
	# Auto-select first visible non-friendly contact (or clear stale selection if all enemies are dark)
	_selected_contact = ""
	if _holotank != null:
		_holotank.set_selected_contact("")
	for u in pic.get("units", []):
		if str(u.get("iff_name", "")) != "FRIENDLY":
			_select_contact(str(u.get("unit_id", "")))
			break
	_refresh_combat_engine_ui()


func _refresh_combat_engine_ui() -> void:
	if _combat_controller == null:
		return
	var pic: Dictionary = _combat_controller.get_bridge_tactical_picture()
	if _holotank != null:
		_holotank.set_tactical_picture(pic)
	if _action_window != null and _action_window.has_method("sync_friendly_visibility"):
		var alive_f: Dictionary = {}
		for u_vis in pic.get("units", []):
			if str(u_vis.get("iff_name", "")) == "FRIENDLY":
				var st_v: String = str(u_vis.get("status_name", "ACTIVE"))
				alive_f[str(u_vis.get("unit_id", ""))] = (st_v == "ACTIVE" or st_v == "DISENGAGING")
		_action_window.sync_friendly_visibility(alive_f)

	# 1. Mission Clock & Outcome
	var elapsed_s: int = int(float(pic.get("sim_time", 0.0)))
	if _mission_clock_label != null:
		_mission_clock_label.text = "T+%02d:%02d" % [elapsed_s / 60, elapsed_s % 60]
	var outcome_str: String = str(pic.get("outcome", "IN_PROGRESS"))
	if _next_event_label != null:
		var conv_hud: Dictionary = pic.get("convoy_status", {})
		var vip_hud: Dictionary = pic.get("vip_status", {})
		if outcome_str != "IN_PROGRESS":
			_next_event_label.text = "MISSION %s" % outcome_str
		elif bool(vip_hud.get("active", false)):
			if bool(vip_hud.get("ambush_triggered", false)):
				_next_event_label.text = "VIP: USFN HERALD (%.0f%% HP · %.2f lm to Hyper)" % [
					float(vip_hud.get("hull_pct", 0.0)),
					float(vip_hud.get("dist_to_hyper_lm", 0.0))
				]
			else:
				_next_event_label.text = "PATROL: NEW GENEVA CORRIDOR (MAINTAIN TREATY SEPARATION)"
		elif bool(conv_hud.get("active", false)):
			_next_event_label.text = "CONVOY %d/%d ALIVE · %d/%d EXTRACTED" % [
				int(conv_hud.get("alive", 0)),
				int(conv_hud.get("total", 6)),
				int(conv_hud.get("extracted", 0)),
				int(conv_hud.get("total", 6))
			]
		else:
			_next_event_label.text = "COMBAT ENGINE · %s" % str(pic.get("mission_id", ""))
	if outcome_str != "IN_PROGRESS" and not _debrief_shown:
		_debrief_shown = true
		_paused = true
		if _pause_button != null:
			_pause_button.disabled = true
			_pause_button.text = "ENDED"
		_set_status("%s — %s" % [outcome_str, str(pic.get("outcome_reason", ""))], COLOR_FRIENDLY if outcome_str != "DEFEAT" else COLOR_ALERT)
		_show_debriefing()

	# 2. Dynamic Left Contacts Panel (all visible non-friendly units + reported inbound hostile salvos)
	var desired_entries: Array[Dictionary] = []
	for u in pic.get("units", []):
		var iff_n: String = str(u.get("iff_name", ""))
		var st_n: String = str(u.get("status_name", "ACTIVE"))
		if iff_n == "FRIENDLY" or st_n == "DESTROYED" or st_n == "HYPERED_OUT":
			continue
		var uid: String = str(u.get("unit_id", ""))
		var status_tag: String = iff_n
		var entry_col: Color = COLOR_ENEMY if iff_n == "HOSTILE" else COLOR_GHOST
		if st_n == "SURRENDERED":
			status_tag = "SURRENDERED"
			entry_col = COLOR_PREDICTION
		elif st_n == "DISENGAGING":
			status_tag = "%s · DISENGAGING" % iff_n
		elif iff_n == "CIVILIAN" or iff_n == "NEUTRAL":
			status_tag = "%s · VERIFIED" % iff_n if bool(u.get("transponder_scanned", false)) else "%s · UNVERIFIED" % iff_n
		desired_entries.append({
			"id": uid,
			"label": "%s\n%.1f lm · %s (%.0f%%)" % [str(u.get("display_name", uid)), float(u.get("distance_lm", 0.0)), status_tag, float(u.get("hull_pct", 100.0))],
			"color": entry_col
		})
	var inbound_count: int = 0
	for s in pic.get("salvos", []):
		if not bool(s.get("is_friendly", false)) and str(s.get("kind_name", "")) == "STRIKE":
			inbound_count += int(s.get("active_count", 0))
			var sid: String = str(s.get("salvo_id", ""))
			var eta_v: int = int(float(s.get("eta_seconds", 0.0)))
			var is_cov: bool = bool(s.get("cm_engaged", false))
			desired_entries.append({
				"id": "salvo:" + sid,
				"label": "INBOUND [%s] (×%d) %s\nETA %02d:%02d · Target: %s" % [sid, int(s.get("active_count", 0)), "[CM INBOUND]" if is_cov else "[UNENGAGED]", eta_v / 60, eta_v % 60, str(s.get("target_unit_id", ""))],
				"color": COLOR_GHOST if is_cov else COLOR_ALERT
			})
	if _contacts_list_box != null:
		var wanted_ids: Dictionary = {}
		for entry in desired_entries:
			var cid: String = entry["id"]
			wanted_ids[cid] = true
			if not _contact_buttons.has(cid):
				var b: Button = _make_button(entry["label"], entry["color"])
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				b.custom_minimum_size.y = 44.0
				b.pressed.connect(_on_target_clicked.bind(cid))
				_contacts_list_box.add_child(b)
				_contact_buttons[cid] = b
			var btn: Button = _contact_buttons[cid]
			btn.visible = true
			btn.text = entry["label"]
			var is_sel_btn: bool = (cid == _selected_contact)
			btn.add_theme_stylebox_override(
				"normal",
				_make_style(
					Color(0.06, 0.11, 0.16) if is_sel_btn else Color(0.024, 0.046, 0.074),
					COLOR_PREDICTION if is_sel_btn else entry["color"],
					6,
					7
				)
			)
		for existing_id in _contact_buttons:
			if not wanted_ids.has(existing_id):
				_contact_buttons[existing_id].visible = false
	if _contact_count_label != null:
		_contact_count_label.text = "%d tracked" % desired_entries.size()

	# 3. Dynamic Tactical Options & Counter-Missile Readiness
	var insp: Dictionary = _combat_controller.get_contact_inspector(_selected_contact)
	# Live-refresh the Contact Inspector (unmask, damage, surrender, destruction) at ~3 Hz
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_inspector_refresh_ms >= 300:
		_last_inspector_refresh_ms = now_ms
		_update_engine_inspector(insp)

	# 3-5. Refresh all modular bridge station panels from one shared context
	var station_ctx: Dictionary = {
		"controller": _combat_controller,
		"session": _session,
		"pic": pic,
		"insp": insp,
		"flag": _combat_controller.engine.get_unit(_combat_controller.flagship_id),
		"selected_contact": _selected_contact,
		"has_unit_target": insp.get("valid", false) and insp.get("kind", "") == "UNIT",
		"inbound_count": inbound_count,
		"active_course_label": _engine_active_course_label,
		"sim_now": float(pic.get("sim_time", 0.0)),
		"focused_tf_id": _focused_tf_id
	}
	if _holotank != null:
		_holotank.set_focused_tf(_focused_tf_id)
	for st_name in _station_views:
		var st_panel = _station_views[st_name]
		if st_panel != null and st_panel.has_method("refresh"):
			st_panel.refresh(station_ctx)

	# 6. Live CIC Log Callouts (skip event types already announced with dedicated officer callouts)
	var cic: Array[Dictionary] = _combat_controller.get_cic_log()
	while _engine_cic_seen < cic.size():
		var entry: Dictionary = cic[_engine_cic_seen]
		_engine_cic_seen += 1
		var e_type: String = str(entry.get("type", ""))
		var e_text: String = str(entry.get("text", ""))
		var handled_by_officer: bool = (
			e_type in [
				"CM_SALVO_RESOLVED",
				"STRIKE_SALVO_RESOLVED",
				"UNIT_SURRENDERED",
				"BOARDING_COMPLETE",
				"MAGAZINES_DRY",
				"HYPER_SPOOLING",
				"UNIT_HYPERED_OUT",
				"ORBIT_OBJECTIVE_READY",
				"HYPER_OUT_READY",
				"REINFORCEMENTS_WARNING",
				"REINFORCEMENTS_ARRIVED",
				"CONTACT_DETECTED",
				"WEDGE_DETECTED",
				"GHOST_SIGNAL_ALERT",
				"MISSILE_TUBES_DAMAGED",
				"MISSILE_TUBE_REPAIRED",
				"ESCORT_STANCE_CHANGED"
			]
			or (e_type == "CM_LAUNCHED" and e_text.begins_with("[TACTICAL]"))
		)
		if not handled_by_officer:
			_show_officer_callout("CIC", e_text, COLOR_PREDICTION)


	_refresh_station_buttons()


func _handle_combat_engine_alerts(fresh_events: Array[Dictionary]) -> void:
	if _combat_controller == null:
		return

	# 1. Immediate alerts for newly revealed ambushers or newly detected gravitic wedges (no auto-pause)
	var ambush_revealed: bool = false
	var wedge_names: Array[String] = []
	var detected_names: Array[String] = []
	for ev in fresh_events:
		var et: String = str(ev.get("type", ""))
		if et == "AMBUSH_REVEALED":
			ambush_revealed = true
		elif et == "WEDGE_DETECTED":
			wedge_names.append(str(ev.get("data", {}).get("display_name", "UNKNOWN CONTACT")))
		elif et == "CONTACT_DETECTED":
			detected_names.append(str(ev.get("data", {}).get("display_name", "UNKNOWN CONTACT")))
	if ambush_revealed:
		if _audio != null:
			_audio.play_klaxon()
			_audio.play_voice("sensors_new_contact", true)
		_show_officer_callout("SENSORS", "GRAVITIC WEDGE SPIKE — VHN AMBUSH WING BRINGING DRIVES ONLINE!", COLOR_ALERT)
		_set_status("ALERT · AMBUSH WING BRINGING GRAV-DRIVES ONLINE!", COLOR_ALERT)
	elif not wedge_names.is_empty():
		if _audio != null:
			_audio.play_klaxon()
			_audio.play_voice("sensors_new_contact", true)
		_show_officer_callout("SENSORS", "GRAVITIC WEDGE DETECTED — %s SPINNING UP DRIVE!" % ", ".join(wedge_names).to_upper(), COLOR_ALERT)
		_set_status("GRAVITIC WEDGE DETECTED · %s" % ", ".join(wedge_names), COLOR_ALERT)
	elif not detected_names.is_empty():
		if _audio != null:
			_audio.play_klaxon()
			_audio.play_voice("sensors_new_contact", true)
		_show_officer_callout("SENSORS", "NEW HOSTILE CONTACT DETECTED — %s!" % ", ".join(detected_names).to_upper(), COLOR_ALERT)
		_set_status("NEW CONTACT DETECTED · %s" % ", ".join(detected_names), COLOR_ALERT)

	# 1b. Counter-missile launch/intercept reports, surrenders, and Marine boarding alerts (with bridge voice!)
	var had_urgent_ghost_alert: bool = false
	for ev in fresh_events:
		var et2: String = str(ev.get("type", ""))
		var d2: Dictionary = ev.get("data", {})
		if et2 == "CM_LAUNCHED":
			var cm_is_friendly: bool = bool(d2.get("is_friendly", false))
			if not cm_is_friendly and bool(d2.get("target_is_player_tf", true)):
				if _audio != null:
					_audio.play_option_ready()
					_audio.play_voice("tactical_enemy_cm", true)
				var l_name: String = str(d2.get("launcher_name", d2.get("launcher_id", "HOSTILE"))).to_upper()
				var cm_cnt: int = int(d2.get("count", 0))
				var ecm_launch_msg: String = "HOSTILE COUNTER-FIRE — %s LAUNCHED ×%d CM AGAINST OUR SALVO!" % [l_name, cm_cnt]
				_show_officer_callout("TACTICAL", ecm_launch_msg, COLOR_PREDICTION)
				_set_status(ecm_launch_msg, COLOR_PREDICTION)
		elif et2 == "CM_SALVO_RESOLVED":
			var n_int: int = int(d2.get("intercepted", 0))
			var n_tot: int = maxi(1, int(d2.get("total_targets", n_int)))
			var n_surv: int = int(d2.get("surviving_targets", 0))
			if bool(d2.get("is_friendly", false)):
				if not bool(d2.get("is_player_tf", true)):
					continue
				if _audio != null:
					var v_id: String = "tac_int_partial_gen"
					if n_surv <= 0 and n_int > 0:
						v_id = "tac_int_all"
					elif n_int <= 0:
						v_id = "tac_int_none"
					elif n_tot == 2 and n_int == 1:
						v_id = "tac_int_1_2"
					elif n_tot == 4 and n_int == 1:
						v_id = "tac_int_1_4"
					elif n_tot == 4 and n_int == 2:
						v_id = "tac_int_2_4"
					elif n_tot == 4 and n_int == 3:
						v_id = "tac_int_3_4"
					_audio.play_voice(v_id, true)
				var cm_msg: String = (
					"COUNTER-MISSILE INTERCEPT COMPLETE — ALL %d WARHEADS DESTROYED!" % n_int
					if n_surv <= 0
					else "COUNTER-MISSILE INTERCEPT: %d DOWNED — %d LEAKERS INBOUND TO PD!" % [n_int, n_surv]
				)
				_show_officer_callout("TACTICAL", cm_msg, COLOR_FRIENDLY if n_surv <= 0 else COLOR_PREDICTION)
				_set_status(cm_msg, COLOR_FRIENDLY if n_surv <= 0 else COLOR_PREDICTION)
			else:
				if not bool(d2.get("target_is_player_tf", true)):
					continue
				if _audio != null:
					var ev_id: String = "tac_ecm_partial"
					if n_surv <= 0 and n_int > 0:
						ev_id = "tac_ecm_all"
					elif n_int <= 0:
						ev_id = "tac_ecm_none"
					elif n_int == 1:
						ev_id = "tac_ecm_lost_1"
					elif n_int == 2:
						ev_id = "tac_ecm_lost_2"
					elif n_int == 3:
						ev_id = "tac_ecm_lost_3"
					_audio.play_voice(ev_id, false)
				var ecm_msg: String = "ENEMY COUNTER-FIRE DOWNED %d — %d WARHEADS STILL TRACKING!" % [n_int, n_surv]
				_show_officer_callout("TACTICAL", ecm_msg, COLOR_PREDICTION)
				_set_status(ecm_msg, COLOR_PREDICTION)
		elif et2 == "UNIT_SURRENDERED":
			if _audio != null:
				_audio.play_voice("comms_boarding_ready", true)
			var s_name: String = str(d2.get("display_name", d2.get("unit_id", "HOSTILE")))
			_show_officer_callout("FLAG COMMS", "%s HAS STRUCK COLORS — READY FOR MARINE BOARDING IN FLAG COMMS!" % s_name.to_upper(), COLOR_PREDICTION)
			_set_status("VESSEL SURRENDERED · Open FLAG COMMS to dispatch Marine Boarding Shuttle!", COLOR_PREDICTION)
		elif et2 == "BOARDING_COMPLETE":
			if _audio != null:
				_audio.play_comms_reply()
				_audio.play_voice("comms_intel_hegemony", true)
			var t_name: String = str(d2.get("true_name", "HOSTILE"))
			var f_id: String = str(d2.get("faction_id", "VHN"))
			_show_officer_callout("FLAG COMMS", "INTEL CAPTURED — %s UNMASKED AS VAELOR HEGEMONY NAVY (%s)!" % [t_name.to_upper(), f_id], COLOR_FRIENDLY)
			_set_status("NAV-CORES CAPTURED · %s confirmed Vaelor Hegemony Navy (%s)!" % [t_name, f_id], COLOR_FRIENDLY)
		elif et2 == "MAGAZINES_DRY":
			if _audio != null:
				_audio.play_klaxon()
			_show_officer_callout("TACTICAL", "ALL STRIKE MAGAZINES DRY — CLOSE TO ENERGY RANGE (<= 0.85 LM) OR HOLD UNTIL RAIDERS WITHDRAW!", COLOR_ALERT)
			_set_status("MAGAZINES DRY · Close to energy range or hold — dry raiders will break off and hyper out", COLOR_ALERT)
		elif et2 == "HYPER_SPOOLING":
			var hs_s: int = int(float(d2.get("eta_seconds", 0.0)))
			_show_officer_callout("EW", "%s SPOOLING HYPER GENERATOR — TRANSLATION IN %02d:%02d!" % [str(d2.get("display_name", "TARGET")).to_upper(), hs_s / 60, hs_s % 60], COLOR_ALERT)
			_set_status("%s will hyper out in %02d:%02d — force surrender before it escapes!" % [str(d2.get("display_name", "Target")), hs_s / 60, hs_s % 60], COLOR_ALERT)
		elif et2 == "UNIT_HYPERED_OUT":
			_show_officer_callout("SENSORS", "%s HAS TRANSLATED INTO HYPER — CONTACT LOST." % str(d2.get("display_name", d2.get("unit_id", "HOSTILE"))).to_upper(), COLOR_PREDICTION)
		elif et2 == "INTERCEPT_TARGET_LOST":
			_engine_active_course_label = "HOLDING POSITION (TARGET LOST)"
		elif et2 == "MISSILE_TUBES_DAMAGED":
			if bool(d2.get("is_friendly", false)):
				if not bool(d2.get("is_player_tf", true)):
					continue
				if _audio != null:
					_audio.play_voice("eng_tubes_damaged", true)
				var t_lost: int = int(d2.get("tubes_lost", 1))
				var t_act: int = int(d2.get("active_tubes", 0))
				var t_max: int = int(d2.get("max_tubes", 0))
				var ship_nm: String = str(d2.get("display_name", "WARSPITE")).to_upper()
				var td_msg: String = "%s: %d MISSILE TUBE(S) OUT OF ORDER (%d/%d ONLINE) — REPAIR IN ENGINEERING!" % [ship_nm, t_lost, t_act, t_max]
				_show_officer_callout("ENGINEERING", td_msg, COLOR_ALERT)
				_set_status(td_msg, COLOR_ALERT)
		elif et2 == "MISSILE_TUBE_REPAIRED":
			if _audio != null:
				_audio.play_voice("eng_subsys_repaired", false)
			var r_act: int = int(d2.get("active_tubes", 0))
			var r_max: int = int(d2.get("max_tubes", 0))
			var tr_msg: String = "MISSILE TUBE RESTORED — %d/%d LAUNCH TUBES ONLINE!" % [r_act, r_max]
			_show_officer_callout("ENGINEERING", tr_msg, COLOR_FRIENDLY)
			_set_status(tr_msg, COLOR_FRIENDLY)
		elif et2 == "ORBIT_OBJECTIVE_READY":
			if _audio != null:
				_audio.play_voice("astro_orbit_ready", true)
			var ob_n: String = str(d2.get("body_name", "CALEDON PRIME")).to_upper()
			var b_hint: String = " (or board surrendered vessel in FLAG COMMS first!)" if bool(d2.get("has_surrendered", false)) else ""
			_show_officer_callout("ASTROGATOR", "SPACE CLEAR — CLICK %s ON HOLOTANK OR PLOT ORBIT TO COMPLETE MISSION!%s" % [ob_n, b_hint.to_upper()], COLOR_FRIENDLY)
			_set_status("SPACE CLEAR · Click %s or Plot Orbit in Astrogator%s" % [ob_n, b_hint], COLOR_FRIENDLY)
		elif et2 == "HYPER_OUT_READY":
			if _audio != null:
				_audio.play_option_ready()
			var ht_n: String = str(d2.get("target_name", "GATE BASTION")).to_upper()
			_show_officer_callout("ASTROGATOR", "%s DESTROYED — PLOT HYPER OUT TO EXTRACT BEFORE MAIN FLEET INTERCEPTS!" % ht_n, COLOR_FRIENDLY)
			_set_status("PRIMARY TARGET DESTROYED · Plot HYPER OUT in Astrogator when ready to extract!", COLOR_FRIENDLY)
		elif et2 == "REINFORCEMENTS_WARNING":
			if _audio != null:
				_audio.play_klaxon()
				_audio.play_voice("sensors_new_contact", true)
			var rw_rem: int = int(float(d2.get("eta_remaining_s", 300.0)))
			_show_officer_callout("SENSORS", "OVERWHELMING VHN MAIN FLEET INBOUND — INTERCEPT IN %02d:%02d! EXTRACT NOW!" % [rw_rem / 60, rw_rem % 60], COLOR_ALERT)
			_set_status("WARNING · VHN MAIN FLEET INBOUND (%02d:%02d) — HYPER OUT!" % [rw_rem / 60, rw_rem % 60], COLOR_ALERT)
		elif et2 == "MID_BATTLE_VIDEO_EVENT":
			_open_mid_battle_video_event(d2)
		elif et2 == "GHOST_SIGNAL_ALERT":
			var g_speaker: String = str(d2.get("speaker", "SENSORS")).to_upper()
			var g_text: String = str(d2.get("text", "Ghost gravitic transient detected!"))
			var g_voice: String = str(d2.get("voice_id", d2.get("voice_clip", "")))
			var g_urgent: bool = bool(d2.get("urgent", false))
			if g_urgent:
				had_urgent_ghost_alert = true
			if _audio != null:
				if g_urgent:
					_audio.play_klaxon()
				else:
					_audio.play_comms_reply()
				if not g_voice.is_empty():
					_audio.play_voice(g_voice, true)
			var g_col: Color = COLOR_ALERT if g_urgent else COLOR_GHOST
			_show_officer_callout(g_speaker, g_text, g_col)
			_set_status("%s · %s" % [g_speaker, g_text], g_col)
		elif et2 == "REINFORCEMENTS_ARRIVED":
			if _audio != null:
				_audio.play_klaxon()
				_audio.play_voice("sensors_cruisers", true)
			_show_officer_callout("SENSORS", "VHN MAIN FLEET VANGUARD ENTERED RANGE — HYPER OUT IMMEDIATELY!", COLOR_ALERT)
			_set_status("CRITICAL · VHN BATTLESHIP & BATTLECRUISER ON INTERCEPT — HYPER OUT!", COLOR_ALERT)
		elif et2 == "STRIKE_SALVO_RESOLVED":
			var imp_c: int = int(d2.get("impacted", 0))
			var pd_c: int = int(d2.get("pd_killed", 0))
			var sw_d: float = float(d2.get("total_sw_dmg", 0.0))
			var hull_d: float = float(d2.get("total_hull_dmg", 0.0))
			var tgt_nm: String = str(d2.get("target_name", d2.get("target_id", "TARGET"))).to_upper()
			var tgt_hc: String = str(d2.get("target_hull_class", "")).to_upper()
			var tgt_dead: bool = bool(d2.get("target_destroyed", false))
			var sw_down: bool = bool(d2.get("target_sw_collapsed", false))
			if bool(d2.get("is_friendly", false)):
				if not bool(d2.get("is_player_tf", true)):
					continue
				if _audio != null:
					if tgt_dead:
						if tgt_hc == "LAC":
							_audio.play_voice("tac_bda_lac_killed", true)
						elif tgt_hc in ["QSHIP", "Q-SHIP"]:
							_audio.play_voice("tac_bda_tender_killed", true)
						elif tgt_hc in ["DD", "FF", "CT"]:
							_audio.play_voice("tac_bda_dd_killed", true)
						else:
							_audio.play_voice("tac_bda_cl_killed", true)
					elif imp_c > 0:
						if tgt_hc in ["LAC", "QSHIP", "Q-SHIP"]:
							_audio.play_voice("tac_bda_generic_hit", false)
						else:
							_audio.play_voice("tac_bda_cl_hit", false)
					else:
						_audio.play_voice("tac_bda_missed", false)
				var bda_msg: String = (
					"TARGET DESTROYED — %s BREAKING UP (%d HIT%s)!" % [tgt_nm, imp_c, "S" if imp_c != 1 else ""]
					if tgt_dead
					else (
						"BDA: %d HIT%s ON %s (SW -%.0f, HULL -%.0f)!" % [imp_c, "S" if imp_c != 1 else "", tgt_nm, sw_d, hull_d]
						if imp_c > 0
						else "BDA: SALVO ON %s NEGATED (%d PD KILLS) — NO DAMAGE!" % [tgt_nm, pd_c]
					)
				)
				_show_officer_callout("TACTICAL", bda_msg, COLOR_FRIENDLY if imp_c > 0 else COLOR_MUTED)
				_set_status(bda_msg, COLOR_FRIENDLY if imp_c > 0 else COLOR_MUTED)
			else:
				var hit_is_flagship: bool = (str(d2.get("target_id", "")) == _combat_controller.flagship_id)
				if imp_c > 0:
					if _audio != null and hit_is_flagship:
						if hull_d > 0.0:
							_audio.play_voice("eng_hit_hull", true)
						elif sw_down:
							_audio.play_voice("eng_hit_sidewall_down", true)
						else:
							_audio.play_voice("eng_hit_sidewall_ok", false)
					var dmg_msg: String = (
						"%s IMPACT: %d HIT%s — HULL BREACH (-%.0f HULL, -%.0f SW)!" % [tgt_nm, imp_c, "S" if imp_c != 1 else "", hull_d, sw_d]
						if hull_d > 0.0
						else "%s IMPACT: %d HIT%s ABSORBED BY SIDEWALL (-%.0f SW)!" % [tgt_nm, imp_c, "S" if imp_c != 1 else "", sw_d]
					)
					var sender_tag: String = "ENGINEERING" if hit_is_flagship else "ESCORT DAMAGE"
					_show_officer_callout(sender_tag, dmg_msg, COLOR_ALERT if hull_d > 0.0 else COLOR_PREDICTION)
					_set_status(dmg_msg, COLOR_ALERT if hull_d > 0.0 else COLOR_PREDICTION)
				elif pd_c > 0:
					if _audio != null:
						_audio.play_voice("tac_pd_clear", false)
					var pd_msg: String = "POINT DEFENSE CLEARED ALL %d INBOUND LEAKERS ON %s!" % [pd_c, tgt_nm]
					_show_officer_callout("TACTICAL", pd_msg, COLOR_FRIENDLY)
					_set_status(pd_msg, COLOR_FRIENDLY)

	# 2. Light-delayed alerts & synced 3D launch cues when hostile strike salvos appear on sensors
	var pic: Dictionary = _combat_controller.get_bridge_tactical_picture()
	var played_salvo_klaxon: bool = had_urgent_ghost_alert
	for s in pic.get("salvos", []):
		if not bool(s.get("is_friendly", false)) and str(s.get("kind_name", "")) == "STRIKE":
			var sid: String = str(s.get("salvo_id", ""))
			if not _engine_reported_salvos.has(sid):
				_engine_reported_salvos[sid] = true
				if _audio != null and not played_salvo_klaxon:
					_audio.play_klaxon()
					played_salvo_klaxon = true
				var cnt: int = int(s.get("active_count", 0))
				var tgt: String = str(s.get("target_unit_id", ""))
				if _action_window != null and _action_window.has_method("consume_combat_cues"):
					_action_window.consume_combat_cues([{
						"cue": "HOSTILE_STRIKE_LAUNCH",
						"launcher_id": str(s.get("launcher_id", "")),
						"target_id": tgt,
						"count": cnt,
						"salvo_id": sid
					}])
				if not had_urgent_ghost_alert:
					_show_officer_callout("TACTICAL", "MISSILE WARNING — INBOUND SALVO [%s] (×%d) TARGETING %s!" % [sid, cnt, tgt.to_upper()], COLOR_ALERT)
					_set_status("INBOUND HOSTILE SALVO [%s] (×%d) DETECTED" % [sid, cnt], COLOR_ALERT)


func _process(delta: float) -> void:
	# Always drain 3D cues (even while paused!) so player-issued strikes & CM launches play in 3D immediately
	if _action_window != null and _action_window.has_method("consume_combat_cues"):
		var immediate_cues: Array[Dictionary] = _combat_controller.drain_cinematic_cues()
		if not immediate_cues.is_empty():
			_action_window.consume_combat_cues(immediate_cues)
	if _is_mission_concluded():
		_paused = true
	if not _paused:
		var eff_mul: float = _time_multiplier
		var any_energy_battle: bool = not _combat_controller.engine.active_energy_beams.is_empty()
		var imminent_impact: bool = false
		for s_imp in _combat_controller.engine.salvos:
			if s_imp.kind == 0 and s_imp.is_active(): # STRIKE salvo
				for m_imp in s_imp.missiles:
					if int(m_imp["status"]) == 0: # IN_FLIGHT
						if float(m_imp["eta_time"]) - _combat_controller.engine.sim_time <= 8.0:
							imminent_impact = true
							break
			if imminent_impact:
				break
		var clear_orbit_warp: bool = _combat_controller.is_clear_orbit_transit_active()
		var in_3d_seq: bool = _action_window != null and _action_window.visible and _action_window.is_in_battle_sequence()
		if clear_orbit_warp and not any_energy_battle and not imminent_impact:
			eff_mul = maxf(eff_mul, 900.0)
			if not _battle_slowdown_active:
				_battle_slowdown_active = true
				_set_status("CLEAR-SPACE TRANSIT · AUTO-WARP 900x -> ORBITAL APPROACH", COLOR_FRIENDLY)
		elif (any_energy_battle or imminent_impact or in_3d_seq) and eff_mul > 1.0:
			eff_mul = 1.0
			if not _battle_slowdown_active:
				_battle_slowdown_active = true
				_set_status(
					"CLOSE-RANGE ENERGY DUEL · AUTO 1x (RESUMES %s)" % _selected_speed if any_energy_battle
					else ("MISSILE IMPACT IMMINENT · AUTO 1x (RESUMES %s)" % _selected_speed if imminent_impact
					else "3D BATTLE SEQUENCE · AUTO 1x (RESUMES %s)" % _selected_speed),
					COLOR_ALERT if any_energy_battle else COLOR_PREDICTION
				)
		elif _battle_slowdown_active:
			_battle_slowdown_active = false
			_set_status("TIME COMPRESSION RESUMED · %s" % _selected_speed, COLOR_MUTED)
		var fresh_events: Array[Dictionary] = _combat_controller.step(delta, eff_mul)
		if _action_window != null and _action_window.has_method("consume_combat_cues"):
			var step_cues: Array[Dictionary] = _combat_controller.drain_cinematic_cues()
			if not step_cues.is_empty():
				_action_window.consume_combat_cues(step_cues)
			elif _action_window.has_method("show_salvo_in_flight") and not _action_window.is_in_battle_sequence():
				var pic_3d: Dictionary = _combat_controller.get_bridge_tactical_picture()
				for s_3d in pic_3d.get("salvos", []):
					if str(s_3d.get("kind_name", "")) == "STRIKE" and int(s_3d.get("active_count", 0)) > 0:
						_action_window.show_salvo_in_flight(bool(s_3d.get("is_friendly", false)), int(s_3d.get("active_count", 4)))
						break
		_handle_combat_engine_alerts(fresh_events)
	_refresh_combat_engine_ui()
	_update_bridge_immersion(delta)


func _update_bridge_immersion(delta: float) -> void:
	_badge_pulse_time += delta
	_sweep_phase = fmod(_sweep_phase + delta * 0.24, 1.0)
	_hit_flash = maxf(0.0, _hit_flash - delta * 1.9)

	# Physical bridge hull-shudder shake & Holotank power flicker on impact (#6)
	if _bridge_shake_timer > 0.0:
		_bridge_shake_timer = maxf(0.0, _bridge_shake_timer - delta)
		if is_instance_valid(_main_margin):
			if _bridge_shake_timer <= 0.0:
				_main_margin.position = Vector2.ZERO
			else:
				var amp: float = _bridge_shake_intensity * (_bridge_shake_timer / 0.55)
				_main_margin.position = Vector2(
					sin(_badge_pulse_time * 95.0) * amp,
					cos(_badge_pulse_time * 112.0) * amp * 0.7
				)
		if is_instance_valid(_holotank):
			var flk: float = 1.0 if _bridge_shake_timer <= 0.0 else (0.72 + 0.28 * absf(sin(_badge_pulse_time * 68.0)))
			_holotank.modulate = Color(1.0, flk, flk, 1.0)
	elif is_instance_valid(_holotank) and _holotank.modulate != Color.WHITE:
		_holotank.modulate = Color.WHITE

	# Smoothly transition entire bridge room into Red-Alert Battle Stations lighting
	var target_red: float = 1.0 if _session.is_battle_stations() else 0.0
	_red_alert_blend = lerpf(_red_alert_blend, target_red, minf(1.0, delta * 3.8))
	if absf(_red_alert_blend - _red_alert_theme_applied) > 0.015:
		_apply_bridge_lighting_theme(_red_alert_blend)
		_red_alert_theme_applied = _red_alert_blend
	if is_instance_valid(_red_alert_overlay):
		_red_alert_overlay.visible = _red_alert_blend > 0.02
		_red_alert_overlay.color = Color(0.76, 0.18, 0.16, 0.85 * _red_alert_blend)
	if _holotank != null:
		_holotank.set_bridge_fx_state(_red_alert_blend, _sweep_phase, _hit_flash)

	# Fade out live officer callout strip
	if is_instance_valid(_callout_panel) and _callout_timer > 0.0:
		_callout_timer = maxf(0.0, _callout_timer - delta)
		if _callout_timer <= 0.0:
			_callout_panel.visible = false
		else:
			_callout_panel.modulate.a = clampf(_callout_timer / 0.8, 0.0, 1.0)

	# Engine-driven CIC tension soundscape, imminent-impact countdown & hull-hit shudder
	if _combat_controller == null or _audio == null:
		return
	var eng = _combat_controller.engine
	var nearest_imp: float = -1.0
	for s_imp in eng.salvos:
		if s_imp.kind != 0 or s_imp.is_friendly or not s_imp.is_active(): # hostile STRIKE salvos only
			continue
		for m_imp in s_imp.missiles:
			if int(m_imp["status"]) != 0: # IN_FLIGHT
				continue
			var eta_imp: float = float(m_imp["eta_time"]) - eng.sim_time
			if eta_imp > 0.0 and (nearest_imp < 0.0 or eta_imp < nearest_imp):
				nearest_imp = eta_imp
	var tension_target: float = 0.0
	if str(_combat_controller.outcome) != "IN_PROGRESS":
		tension_target = 0.0
	elif nearest_imp > 0.0 and nearest_imp <= 60.0:
		tension_target = 0.95
	elif _session.is_battle_stations():
		tension_target = 0.52
	_audio.set_tension_level(tension_target, delta)

	if nearest_imp > 0.0 and nearest_imp <= 10.5 and not _paused:
		var sec_left: int = int(ceil(nearest_imp))
		if not _brace_voice_fired_wave:
			_brace_voice_fired_wave = true
			_audio.play_voice("tac_brace_pd", true)
		if sec_left != _countdown_last_sec and sec_left >= 1 and sec_left <= 10:
			_countdown_last_sec = sec_left
			_audio.play_countdown_tick(sec_left <= 3)
			_show_officer_callout("TACTICAL", "IMPACT IN %ds — ALL HANDS BRACE · PD WEAPONS FREE!" % sec_left, COLOR_ALERT)
	elif nearest_imp < 0.0 or nearest_imp > 15.0:
		_countdown_last_sec = -1
		_brace_voice_fired_wave = false

	var flag_u = eng.get_unit(_combat_controller.flagship_id)
	if flag_u != null:
		var hp_sum: float = flag_u.hull_hp + flag_u.port_sidewall_hp + flag_u.starboard_sidewall_hp
		if _prev_warspite_hp_sum >= 0.0 and hp_sum < _prev_warspite_hp_sum - 0.1:
			var hull_drop: bool = flag_u.hull_hp < _prev_vox_hull_hp - 0.5
			_hit_flash = 1.0
			_bridge_shake_timer = 0.58 if hull_drop else 0.36
			_bridge_shake_intensity = 7.5 if hull_drop else 3.8
			_audio.play_hull_impact(hull_drop)
		_prev_warspite_hp_sum = hp_sum
		_prev_vox_hull_hp = flag_u.hull_hp


func _pick_intercept_report_voice(destroyed: int, total: int, remaining: int) -> String:
	if remaining <= 0 and destroyed > 0:
		return "tac_int_all"
	if destroyed <= 0:
		return "tac_int_none"
	if total == 4:
		if destroyed == 3:
			return "tac_int_3_4"
		if destroyed == 2:
			return "tac_int_2_4"
		if destroyed == 1:
			return "tac_int_1_4"
	if total == 2 and destroyed == 1:
		return "tac_int_1_2"
	return "tac_int_partial_gen"


func _pick_enemy_cm_report_voice(lost: int, survivors: int) -> String:
	if lost <= 0:
		return "tac_ecm_none"
	if survivors <= 0:
		return "tac_ecm_all"
	if lost == 1:
		return "tac_ecm_lost_1"
	if lost == 2:
		return "tac_ecm_lost_2"
	if lost == 3:
		return "tac_ecm_lost_3"
	return "tac_ecm_partial"


func _apply_bridge_lighting_theme(blend: float) -> void:
	if is_instance_valid(_bridge_bg_rect):
		_bridge_bg_rect.color = COLOR_BACKGROUND.lerp(COLOR_BACKGROUND_RED, blend)
	var p_fill: Color = COLOR_PANEL.lerp(COLOR_PANEL_RED, blend)
	var p_edge: Color = COLOR_PANEL_EDGE.lerp(COLOR_PANEL_EDGE_RED, blend)
	for panel in _bridge_panels:
		if is_instance_valid(panel):
			panel.add_theme_stylebox_override("panel", _make_style(p_fill, p_edge, 8, 9))


func _show_officer_callout(station: String, message: String, accent: Color) -> void:
	if not is_instance_valid(_callout_panel):
		return
	_callout_station_label.text = "[%s]" % station
	_callout_station_label.add_theme_color_override("font_color", accent)
	_callout_msg_label.text = message
	_callout_panel.add_theme_stylebox_override(
		"panel",
		_make_style(Color(0.02, 0.03, 0.05, 0.90), accent, 6, 6)
	)
	_callout_panel.visible = true
	_callout_panel.modulate.a = 1.0
	_callout_timer = 5.5
	if _session != null:
		var t_now: float = float(_combat_controller.engine.sim_time) if (_combat_controller != null and _combat_controller.engine != null) else 0.0
		_session.add_cic_log(station, message, "INFO", t_now)
		_refresh_cic_log_drawer()


func _toggle_sfx_mute() -> void:
	if _audio == null:
		return
	_audio.set_muted(not _audio.is_muted())
	if not _audio.is_muted():
		_audio.play_click()
	_refresh_sfx_button()


func _refresh_sfx_button() -> void:
	if not is_instance_valid(_sfx_button) or _audio == null:
		return
	var on: bool = not _audio.is_muted()
	_sfx_button.text = "SFX: ON" if on else "SFX: MUTE"
	var accent: Color = COLOR_GHOST if on else COLOR_PANEL_EDGE
	_sfx_button.add_theme_stylebox_override(
		"normal",
		_make_style(Color(0.045, 0.085, 0.13), accent, 6, 7)
	)


func _unhandled_key_input(event: InputEvent) -> void:
	if _briefing_overlay.visible or _debriefing_overlay.visible:
		return
	if is_instance_valid(_victory_comm_overlay) and _victory_comm_overlay.visible:
		return
	if is_instance_valid(_sector_map_overlay) and _sector_map_overlay.visible:
		return
	if (
		event is InputEventKey
		and event.pressed
		and not event.echo
	):
		if event.keycode == KEY_SPACE:
			_toggle_pause()
		elif event.keycode == KEY_TAB:
			_toggle_holotank_map_mode()
		elif event.keycode == KEY_F1:
			_set_focused_tf("")
		elif event.keycode == KEY_F2:
			var tfs: Array[Dictionary] = _combat_controller.get_allied_task_forces()
			if not tfs.is_empty():
				_set_focused_tf(str(tfs[0]["unit_id"]))
		elif event.ctrl_pressed and event.shift_pressed and (event.keycode == KEY_1 or event.physical_keycode == KEY_1):
			_dev_trigger_victory(false)
		elif event.ctrl_pressed and event.shift_pressed and (event.keycode == KEY_2 or event.physical_keycode == KEY_2):
			_dev_trigger_victory(true)


func _dev_trigger_victory(with_intel: bool) -> void:
	var CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
	if _combat_controller.mission_id == "M08":
		_combat_controller.set_mission_flag("m08_feint_revealed", true)
		_combat_controller.set_mission_flag("m08_invasion_revealed", true)
		for hid in ["vhn_ironclad", "vhn_fang_1", "vhn_picket_1", "vhn_picket_2", "vhn_dominion_1", "vhn_dominion_2", "vhn_bastion_1", "vhn_lancer_1", "vhn_lancer_2"]:
			var hu = _combat_controller.engine.get_unit(hid)
			if hu != null:
				hu.status = CombatUnitRef.Status.DESTROYED
				hu.hull_hp = 0.0
		if not with_intel:
			for tf_loss_id in ["sovereign", "tempest", "sentinel"]:
				var tlu = _combat_controller.engine.get_unit(tf_loss_id)
				if tlu != null:
					tlu.status = CombatUnitRef.Status.DESTROYED
					tlu.hull_hp = 0.0
		_combat_controller.outcome = "VICTORY" if with_intel else "PARTIAL_VICTORY"
		_combat_controller.outcome_reason = (
			"DECISIVE VICTORY — NEW GENEVA HELD: Both Vaelor Dominion assault transports destroyed with Task Force 14.4 intact (DEV)."
			if with_intel
			else "COSTLY VICTORY — NEW GENEVA SAVED: Vaelor invasion broken before reaching New Geneva II, but Task Force 14.4 suffered heavy losses (DEV)."
		)
	elif _combat_controller.mission_id == "M07":
		_combat_controller.set_mission_flag("m07_raiders_unmasked", true)
		_combat_controller.set_mission_flag("m07_factories_lost", true)
		for fid in ["vespera_forge_1", "vespera_glaive_ring", "vespera_refinery_3"]:
			var fu = _combat_controller.engine.get_unit(fid)
			if fu != null:
				fu.status = CombatUnitRef.Status.DESTROYED
				fu.hull_hp = 0.0
		var killed_ids: Array[String] = ["vhn_shadow_1", "vhn_shadow_2"]
		if with_intel:
			killed_ids = ["vhn_nightblade", "vhn_ashrend", "vhn_ironfang", "vhn_shadow_1", "vhn_shadow_2"]
		for rid in ["vhn_nightblade", "vhn_ashrend", "vhn_ironfang", "vhn_shadow_1", "vhn_shadow_2", "vhn_shadow_3", "vhn_shadow_4"]:
			var ru = _combat_controller.engine.get_unit(rid)
			if ru != null:
				if rid in killed_ids:
					ru.status = CombatUnitRef.Status.DESTROYED
					ru.hull_hp = 0.0
				else:
					ru.status = CombatUnitRef.Status.HYPERED_OUT
		_combat_controller.outcome = "VICTORY" if with_intel else "PARTIAL_VICTORY"
		_combat_controller.outcome_reason = (
			"Heavy Retribution: Vespera's factories fell, but Task Force 14.2 destroyed 5/7 Vaelor raiders before hyper (DEV)."
			if with_intel
			else "Pyrrhic Victory: Vaelor raiders driven from Vespera after destroying the orbital factories; 2/7 raiders destroyed (DEV)."
		)
	elif _combat_controller.mission_id == "M06":
		_combat_controller._m06_mercury_arrived = true
		var fq_dev = _combat_controller.engine.get_unit("furnace_queen")
		if fq_dev != null:
			fq_dev.status = CombatUnitRef.Status.SURRENDERED if with_intel else CombatUnitRef.Status.DESTROYED
			fq_dev.boarded = with_intel
		_combat_controller.engine.intel_captured = with_intel
		_combat_controller.outcome = "VICTORY"
		_combat_controller.outcome_reason = (
			"RANS Mercury reached Ashfall orbit AND BNS Furnace Queen boarded (DEV)."
			if with_intel
			else "RANS Mercury reached Ashfall orbit and BNS Furnace Queen neutralized (DEV)."
		)
	elif _combat_controller.mission_id == "M05":
		var vh = _combat_controller.engine.get_unit("usfn_herald")
		if vh != null:
			vh.status = CombatUnitRef.Status.HYPERED_OUT
		_combat_controller.engine.intel_captured = with_intel
		_combat_controller.outcome = "VICTORY"
		_combat_controller.outcome_reason = (
			"USFN Herald escaped into hyper AND captured raider nav-cores prove Vaelor's false flag (DEV)."
			if with_intel
			else "USFN Herald escaped into hyper with the Veridian investigators (DEV)."
		)
	elif _combat_controller.mission_id == "M04":
		if with_intel:
			for i in range(1, 7):
				var uf = _combat_controller.engine.get_unit("freighter_%d" % i)
				if uf != null:
					uf.status = CombatUnitRef.Status.HYPERED_OUT
			_combat_controller.outcome = "VICTORY"
			_combat_controller.outcome_reason = "All 6/6 Caledon electronics freighters safely reached the Vespera Jump Gate (DEV)."
		else:
			for i in range(1, 5):
				var uf_d = _combat_controller.engine.get_unit("freighter_%d" % i)
				if uf_d != null:
					uf_d.status = CombatUnitRef.Status.DESTROYED
			for i in range(5, 7):
				var uf_s = _combat_controller.engine.get_unit("freighter_%d" % i)
				if uf_s != null:
					uf_s.status = CombatUnitRef.Status.HYPERED_OUT
			_combat_controller.outcome = "PARTIAL_VICTORY"
			_combat_controller.outcome_reason = "Only 2/6 Caledon electronics freighters reached the Vespera Jump Gate (DEV)."
	elif _combat_controller.mission_id == "M03":
		var gb = _combat_controller.engine.get_unit("gate_bastion")
		if with_intel:
			if gb != null:
				gb.status = CombatUnitRef.Status.DESTROYED
			_combat_controller.outcome = "VICTORY"
			_combat_controller.outcome_reason = "Gate Bastion destroyed and Task Force translated safely into hyper (DEV)."
		else:
			if gb != null:
				gb.status = CombatUnitRef.Status.ACTIVE
			_combat_controller.outcome = "ESCAPED"
			_combat_controller.outcome_reason = "Task Force extracted across the hyper-limit before destroying the Gate Bastion (DEV)."
	else:
		_combat_controller.outcome = "VICTORY" if with_intel else "PARTIAL_VICTORY"
		_combat_controller.outcome_reason = (
			"VHN Q-Ship 'Starlight' surrendered with intact nav-core (DEV)."
			if with_intel
			else "VHN Q-Ship 'Starlight' destroyed; partial wreckage intel recovered (DEV)."
		)
	_debrief_shown = true
	_paused = true
	if _pause_button != null:
		_pause_button.text = "RESUME"
	_show_debriefing()


func _open_sector_map(auto_select_active: bool = false) -> void:
	if _audio != null:
		_audio.play_click()
	var camp_ev: Node = get_node_or_null("/root/CampaignState")
	if camp_ev != null and bool(camp_ev.get("veridian_event_pending")):
		if is_instance_valid(_action_window):
			_action_window.visible = false
		get_tree().change_scene_to_file("res://scenes/story_event_veridian.tscn")
		return
	if camp_ev != null and bool(camp_ev.get("concordia_event_pending")):
		if is_instance_valid(_action_window):
			_action_window.visible = false
		get_tree().change_scene_to_file("res://scenes/story_event_concordia.tscn")
		return
	if camp_ev != null and bool(camp_ev.get("cinder_event_pending")):
		if is_instance_valid(_action_window):
			_action_window.visible = false
		get_tree().change_scene_to_file("res://scenes/story_event_cinder.tscn")
		return
	if camp_ev != null and bool(camp_ev.get("dauntless_event_pending")):
		if is_instance_valid(_action_window):
			_action_window.visible = false
		get_tree().change_scene_to_file("res://scenes/story_event_dauntless.tscn")
		return
	if not is_instance_valid(_sector_map_overlay):
		var scene: PackedScene = load("res://scenes/sector_map.tscn") as PackedScene
		if scene == null:
			return
		_sector_map_overlay = scene.instantiate()
		_sector_map_overlay.set_overlay_mode(true)
		_sector_map_overlay.closed.connect(_close_sector_map)
		if _sector_map_overlay.has_signal("mission_launch_requested"):
			_sector_map_overlay.mission_launch_requested.connect(_on_sector_mission_launch)
		add_child(_sector_map_overlay)
	if _sector_map_overlay.has_method("refresh_from_campaign"):
		_sector_map_overlay.refresh_from_campaign(auto_select_active)
	_sector_map_paused_sim = not _paused
	if not _paused:
		_paused = true
		_pause_button.text = "RESUME"
	_sector_map_overlay.visible = true
	_sector_map_overlay.move_to_front()


func _on_sector_mission_launch(mission_id: String) -> void:
	var camp: Node = get_node_or_null("/root/CampaignState")
	if mission_id == "story_veridian":
		_close_sector_map()
		if is_instance_valid(_action_window):
			_action_window.visible = false
		get_tree().change_scene_to_file("res://scenes/story_event_veridian.tscn")
		return
	if mission_id == "story_concordia":
		_close_sector_map()
		if is_instance_valid(_action_window):
			_action_window.visible = false
		get_tree().change_scene_to_file("res://scenes/story_event_concordia.tscn")
		return
	if mission_id == "story_cinder":
		_close_sector_map()
		if is_instance_valid(_action_window):
			_action_window.visible = false
		get_tree().change_scene_to_file("res://scenes/story_event_cinder.tscn")
		return
	if mission_id == "story_dauntless":
		_close_sector_map()
		if is_instance_valid(_action_window):
			_action_window.visible = false
		get_tree().change_scene_to_file("res://scenes/story_event_dauntless.tscn")
		return
	if camp != null:
		camp.active_mission_id = mission_id
	_close_sector_map()
	if mission_id == "mission_01" or mission_id == "mission_02a" or mission_id == "mission_02b" or mission_id == "mission_03" or mission_id == "mission_04" or mission_id == "mission_05" or mission_id == "mission_06" or mission_id == "mission_07" or mission_id == "mission_08" or mission_id == "mission_09":
		_restart_mission()


func _ensure_mid_battle_video_overlay() -> void:
	if is_instance_valid(_mid_battle_video_overlay):
		return
	_mid_battle_video_overlay = Control.new()
	_mid_battle_video_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mid_battle_video_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_mid_battle_video_overlay.visible = false
	add_child(_mid_battle_video_overlay)

	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.018, 0.032, 0.92)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mid_battle_video_overlay.add_child(bg)

	var frame := PanelContainer.new()
	frame.anchor_left = 0.08
	frame.anchor_top = 0.07
	frame.anchor_right = 0.92
	frame.anchor_bottom = 0.93
	frame.add_theme_stylebox_override("panel", _make_style(Color(0.028, 0.052, 0.088, 0.98), Color(0.98, 0.82, 0.36, 0.95), 8, 14))
	_mid_battle_video_overlay.add_child(frame)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	frame.add_child(col)

	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 10)
	col.add_child(hrow)

	var tbox := VBoxContainer.new()
	tbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tbox.add_theme_constant_override("separation", 2)
	_mid_battle_video_title = _make_label("TACTICAL VIDEO FEED", 16, Color(0.98, 0.82, 0.36))
	tbox.add_child(_mid_battle_video_title)
	_mid_battle_video_subtitle = _make_label("LIVE IN-BATTLE TRANSMISSION", 10, COLOR_MUTED)
	tbox.add_child(_mid_battle_video_subtitle)
	hrow.add_child(tbox)

	var skip_btn: Button = _make_button("RETURN TO BRIDGE (ESC)", Color(0.98, 0.82, 0.36))
	skip_btn.custom_minimum_size = Vector2(180.0, 32.0)
	skip_btn.pressed.connect(_close_mid_battle_video_event)
	hrow.add_child(skip_btn)

	var stage := PanelContainer.new()
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.add_theme_stylebox_override("panel", _make_style(Color(0.012, 0.022, 0.04, 1.0), Color(0.18, 0.36, 0.52, 0.92), 6, 4))
	col.add_child(stage)

	_mid_battle_video_player = VideoStreamPlayer.new()
	_mid_battle_video_player.expand = true
	_mid_battle_video_player.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mid_battle_video_player.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mid_battle_video_player.finished.connect(_close_mid_battle_video_event)
	stage.add_child(_mid_battle_video_player)

	_mid_battle_video_portrait = TextureRect.new()
	_mid_battle_video_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mid_battle_video_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mid_battle_video_portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mid_battle_video_portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mid_battle_video_portrait.visible = false
	stage.add_child(_mid_battle_video_portrait)

	var fbox := VBoxContainer.new()
	fbox.add_theme_constant_override("separation", 4)
	col.add_child(fbox)

	_mid_battle_video_speaker = _make_label("", 11, Color(0.32, 0.88, 1.0))
	fbox.add_child(_mid_battle_video_speaker)
	_mid_battle_video_caption = _make_label("", 13, COLOR_TEXT)
	_mid_battle_video_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fbox.add_child(_mid_battle_video_caption)
	_mid_battle_video_status = _make_label("", 10, COLOR_MUTED)
	fbox.add_child(_mid_battle_video_status)


func _open_mid_battle_video_event(data: Dictionary) -> void:
	_ensure_mid_battle_video_overlay()
	_mid_battle_video_paused_sim = not _paused
	if not _paused:
		_paused = true
		if is_instance_valid(_pause_button):
			_pause_button.text = "RESUME"
	_mid_battle_video_title.text = str(data.get("title", "IN-BATTLE VIDEO EVENT"))
	_mid_battle_video_subtitle.text = str(data.get("subtitle", "LIVE TACTICAL FEED"))
	_mid_battle_video_speaker.text = str(data.get("speaker", "CIC COMMAND"))
	_mid_battle_video_caption.text = str(data.get("caption", ""))

	var vpath: String = str(data.get("video_path", ""))
	var has_vid: bool = not vpath.is_empty() and (ResourceLoader.exists(vpath) or FileAccess.file_exists(ProjectSettings.globalize_path(vpath)))
	var ppath: String = str(data.get("portrait_path", ""))

	if has_vid:
		_mid_battle_video_portrait.visible = false
		_mid_battle_video_player.visible = true
		var stream := VideoStreamTheora.new()
		stream.file = vpath
		_mid_battle_video_player.stream = stream
		_mid_battle_video_player.volume_db = -80.0 if (_audio != null and _audio.is_muted()) else 1.5
		_mid_battle_video_player.play()
		_mid_battle_video_status.text = "PLAYING IN-BATTLE FEED  ·  SIMULATION PAUSED"
	else:
		_mid_battle_video_player.stop()
		_mid_battle_video_player.visible = false
		var tex: Texture2D = null
		if not ppath.is_empty():
			if ResourceLoader.exists(ppath):
				tex = ResourceLoader.load(ppath) as Texture2D
			elif FileAccess.file_exists(ProjectSettings.globalize_path(ppath)):
				var img := Image.new()
				if img.load(ProjectSettings.globalize_path(ppath)) == OK:
					tex = ImageTexture.create_from_image(img)
		_mid_battle_video_portrait.texture = tex
		_mid_battle_video_portrait.visible = tex != null
		_mid_battle_video_status.text = "TACTICAL COMMS FEED  ·  SIMULATION PAUSED (CLICK RETURN TO BRIDGE TO RESUME)"

	_mid_battle_video_overlay.visible = true
	_mid_battle_video_overlay.move_to_front()


func _close_mid_battle_video_event() -> void:
	if is_instance_valid(_mid_battle_video_player):
		_mid_battle_video_player.stop()
	if is_instance_valid(_mid_battle_video_overlay):
		_mid_battle_video_overlay.visible = false
	if _mid_battle_video_paused_sim:
		_paused = false
		if is_instance_valid(_pause_button):
			_pause_button.text = "PAUSE"
		_mid_battle_video_paused_sim = false


func _close_sector_map() -> void:
	if _audio != null:
		_audio.play_click()
	if is_instance_valid(_sector_map_overlay):
		_sector_map_overlay.visible = false
	if _sector_map_paused_sim:
		_paused = false
		_pause_button.text = "PAUSE"
		_sector_map_paused_sim = false


func _build_layout() -> void:
	_bridge_bg_rect = ColorRect.new()
	_bridge_bg_rect.color = COLOR_BACKGROUND
	_bridge_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bridge_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bridge_bg_rect)

	var margin: MarginContainer = MarginContainer.new()
	_main_margin = margin
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	var layout: VBoxContainer = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	margin.add_child(layout)

	_build_header(layout)
	_build_main_panels(layout)
	_build_stations(layout)
	_build_footer(layout)

	# Sleek steady 2px crimson bulkhead alert strip along the top edge (zero wash over text)
	_red_alert_overlay = ColorRect.new()
	_red_alert_overlay.color = Color(0.76, 0.18, 0.16, 0.0)
	_red_alert_overlay.anchor_left = 0.0
	_red_alert_overlay.anchor_right = 1.0
	_red_alert_overlay.anchor_top = 0.0
	_red_alert_overlay.anchor_bottom = 0.0
	_red_alert_overlay.offset_bottom = 3.0
	_red_alert_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_red_alert_overlay.visible = false
	add_child(_red_alert_overlay)


func _build_header(parent: VBoxContainer) -> void:
	var header_panel: PanelContainer = _make_panel()
	header_panel.custom_minimum_size.y = 58.0
	parent.add_child(header_panel)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	header_panel.add_child(row)

	var camp_hdr: Node = get_node_or_null("/root/CampaignState")
	var cmdr_prof = camp_hdr.get_commander() if (camp_hdr != null and camp_hdr.has_method("get_commander")) else null
	if cmdr_prof != null:
		var cmdr_frame: PanelContainer = PanelContainer.new()
		cmdr_frame.custom_minimum_size = Vector2(44.0, 44.0)
		cmdr_frame.add_theme_stylebox_override("panel", _make_style(Color(0.015, 0.03, 0.05), cmdr_prof.get_style_accent(), 5, 2))
		cmdr_frame.tooltip_text = "%s (%s)\nCommand Style: %s\nPerk: %s" % [
			cmdr_prof.get_full_title(),
			cmdr_prof.get_pronouns_label(),
			cmdr_prof.get_style_title(),
			cmdr_prof.get_style_perk_short()
		]
		var cmdr_tex: TextureRect = TextureRect.new()
		cmdr_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cmdr_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		cmdr_tex.custom_minimum_size = Vector2(38.0, 38.0)
		cmdr_tex.texture = cmdr_prof.load_portrait_texture()
		cmdr_frame.add_child(cmdr_tex)
		row.add_child(cmdr_frame)

	var mission_column: VBoxContainer = VBoxContainer.new()
	mission_column.add_theme_constant_override("separation", 2)
	mission_column.custom_minimum_size.x = 220.0
	mission_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(mission_column)
	var cmdr_tag: String = ("  ·  %s (%s)" % [cmdr_prof.get_short_title(), cmdr_prof.get_style_title()]) if cmdr_prof != null else ""
	var hdr_title: Label = _make_label("TASK GROUP 14.2  /  RANS WARSPITE" + cmdr_tag, 13, COLOR_TEXT)
	hdr_title.clip_text = true
	hdr_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mission_column.add_child(hdr_title)
	_mission_title_label = _make_label("", 11, COLOR_MUTED)
	_mission_title_label.clip_text = true
	_mission_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mission_column.add_child(_mission_title_label)

	_alert_button = _make_button(_alert_state, COLOR_ALERT)
	_alert_button.custom_minimum_size = Vector2(162.0, 36.0)
	_alert_button.pressed.connect(_toggle_alert)
	row.add_child(_alert_button)

	var clock_column: VBoxContainer = VBoxContainer.new()
	clock_column.add_theme_constant_override("separation", 2)
	clock_column.custom_minimum_size.x = 165.0
	clock_column.add_child(_make_label("MISSION CLOCK", 10, COLOR_MUTED))
	_mission_clock_label = _make_label("T+00:00", 13, COLOR_TEXT)
	clock_column.add_child(_mission_clock_label)
	_next_event_label = _make_label("", 10, COLOR_MUTED)
	_next_event_label.custom_minimum_size.x = 165.0
	_next_event_label.clip_text = true
	_next_event_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	clock_column.add_child(_next_event_label)
	row.add_child(clock_column)

	_pause_button = _make_button("PAUSE", COLOR_PREDICTION)
	_pause_button.custom_minimum_size = Vector2(62.0, 34.0)
	_pause_button.pressed.connect(_toggle_pause)
	row.add_child(_pause_button)

	_action_cam_button = _make_button("3D CAM: ON", COLOR_GHOST)
	_action_cam_button.custom_minimum_size = Vector2(86.0, 34.0)
	_action_cam_button.tooltip_text = "Open or close the separate 3D Optical / Drone Action Window (draggable to a second monitor)."
	_action_cam_button.pressed.connect(_toggle_action_window)
	row.add_child(_action_cam_button)

	_sfx_button = _make_button("SFX: ON", COLOR_GHOST)
	_sfx_button.custom_minimum_size = Vector2(70.0, 34.0)
	_sfx_button.tooltip_text = "Toggle bridge audio alerts (klaxon, comms chimes, tactical pings & ambient reactor hum)."
	_sfx_button.pressed.connect(_toggle_sfx_mute)
	row.add_child(_sfx_button)

	_debrief_header_button = _make_button("DEBRIEF / EXIT", COLOR_FRIENDLY)
	_debrief_header_button.custom_minimum_size = Vector2(108.0, 34.0)
	_debrief_header_button.visible = false
	_debrief_header_button.pressed.connect(_show_debriefing)
	row.add_child(_debrief_header_button)

	var time_controls: HBoxContainer = HBoxContainer.new()
	time_controls.add_theme_constant_override("separation", 3)
	for speed in ["1x", "4x", "10x", "20x", "50x", "100x"]:
		var speed_button: Button = _make_button(speed, COLOR_FRIENDLY)
		speed_button.custom_minimum_size = Vector2(42.0, 34.0) if speed == "100x" else Vector2(36.0, 34.0)
		speed_button.pressed.connect(_set_speed.bind(speed))
		time_controls.add_child(speed_button)
		_speed_buttons[speed] = speed_button
	row.add_child(time_controls)


func _build_main_panels(parent: VBoxContainer) -> void:
	var content: HBoxContainer = HBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(content)

	_build_contact_panel(content)
	_build_holotank_panel(content)
	_build_detail_panel(content)


func _build_contact_panel(parent: HBoxContainer) -> void:
	var panel: PanelContainer = _make_panel()
	panel.custom_minimum_size.x = 250.0
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	column.add_child(_make_label("CONTACTS", 12, COLOR_TEXT))
	_contact_count_label = _make_label("", 10, COLOR_MUTED)
	column.add_child(_contact_count_label)
	_contacts_list_box = VBoxContainer.new()
	_contacts_list_box.add_theme_constant_override("separation", 5)
	column.add_child(_contacts_list_box)

	var detail_divider: HSeparator = HSeparator.new()
	column.add_child(detail_divider)
	column.add_child(_make_label("CONTACT INSPECTOR", 11, COLOR_TEXT))
	_detail_title = _make_label("", 13, COLOR_GHOST)
	_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_detail_title)
	_detail_range = _make_label("", 10, COLOR_TEXT)
	_detail_range.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_detail_range)
	_detail_age = _make_label("", 10, COLOR_MUTED)
	_detail_age.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_detail_age)
	_detail_quality = _make_label("", 10, COLOR_PREDICTION)
	_detail_quality.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_detail_quality)
	_detail_note = _make_label("", 10, COLOR_MUTED)
	_detail_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_detail_note)

	var sensor_divider: HSeparator = HSeparator.new()
	column.add_child(sensor_divider)
	_sensor_picture_label = _make_label("PASSIVE SENSOR PICTURE", 10, COLOR_MUTED)
	_sensor_picture_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_sensor_picture_label)


func _build_holotank_panel(parent: HBoxContainer) -> void:
	var panel: PanelContainer = _make_panel()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)

	var heading: HBoxContainer = HBoxContainer.new()
	heading.add_theme_constant_override("separation", 10)
	column.add_child(heading)
	_holotank_heading_label = _make_label(
		"HOLOTANK",
		13,
		COLOR_TEXT
	)
	heading.add_child(_holotank_heading_label)
	var heading_spacer: Control = Control.new()
	heading_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(heading_spacer)
	heading.add_child(_make_label("SCROLL TO ZOOM", 10, COLOR_MUTED))
	_map_mode_button = _make_button("SYSTEM MAP (TAB)", COLOR_PREDICTION)
	_map_mode_button.custom_minimum_size = Vector2(138.0, 24.0)
	_map_mode_button.tooltip_text = "Toggle between TG 14.2 Tactical View and the full true-scale Caledon Star System Atlas (0-55 lm)."
	_map_mode_button.pressed.connect(_toggle_holotank_map_mode)
	heading.add_child(_map_mode_button)
	_sector_map_button = _make_button("SECTOR MAP", COLOR_GHOST)
	_sector_map_button.custom_minimum_size = Vector2(104.0, 24.0)
	_sector_map_button.tooltip_text = "Open the Strategic Sector Atlas showing all 17 star systems, hyper-junction lanes, and faction stats."
	_sector_map_button.pressed.connect(_open_sector_map)
	heading.add_child(_sector_map_button)

	_holotank = HolotankView.new()
	_holotank.custom_minimum_size = Vector2(400.0, 300.0)
	_holotank.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_holotank.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_holotank.clip_contents = true
	_holotank.contact_clicked.connect(_on_target_clicked)
	_holotank.intercept_option_clicked.connect(_order_intercept_course)
	_holotank.waypoint_plotted.connect(_plot_custom_waypoint)
	_holotank.map_mode_changed.connect(_on_holotank_map_mode_changed)
	column.add_child(_holotank)

	# Floating Live Bridge Officer Callout Strip inside the Holotank top-right/center (auto-wraps cleanly)
	_callout_panel = PanelContainer.new()
	_callout_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout_panel.anchor_left = 0.26
	_callout_panel.anchor_right = 0.98
	_callout_panel.anchor_top = 0.0
	_callout_panel.anchor_bottom = 0.0
	_callout_panel.offset_top = 10.0
	_callout_panel.offset_bottom = 44.0
	_callout_panel.visible = false
	var callout_row: HBoxContainer = HBoxContainer.new()
	callout_row.add_theme_constant_override("separation", 8)
	callout_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout_panel.add_child(callout_row)
	_callout_station_label = _make_label("[SENSORS]", 11, COLOR_GHOST)
	_callout_station_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_callout_station_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	callout_row.add_child(_callout_station_label)
	_callout_msg_label = _make_label("", 11, COLOR_TEXT)
	_callout_msg_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_callout_msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_callout_msg_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	callout_row.add_child(_callout_msg_label)
	_holotank.add_child(_callout_panel)

	var legend: HBoxContainer = HBoxContainer.new()
	legend.add_theme_constant_override("separation", 14)
	column.add_child(legend)
	legend.add_child(_make_label("● FRIENDLY", 10, COLOR_FRIENDLY))
	legend.add_child(_make_label("◌ GHOST", 10, COLOR_GHOST))
	legend.add_child(_make_label("⊕ PREDICTED", 10, COLOR_PREDICTION))
	legend.add_child(_make_label("● HOSTILE", 10, COLOR_ENEMY))
	legend.add_child(_make_label("▶ MISSILE", 10, COLOR_PREDICTION))


func _build_detail_panel(parent: HBoxContainer) -> void:
	var panel: PanelContainer = _make_panel()
	panel.custom_minimum_size.x = 285.0
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)

	_station_title_label = _make_label("TACTICAL STATION", 13, COLOR_TEXT)
	column.add_child(_station_title_label)
	_station_subtitle_label = _make_label("", 10, COLOR_MUTED)
	_station_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_station_subtitle_label)

	var header_divider: HSeparator = HSeparator.new()
	column.add_child(header_divider)

	# --- MODULAR BRIDGE STATIONS ---
	var tactical_view: TacticalStation = TacticalStation.new()
	tactical_view.flight_profile_selected.connect(_set_salvo_flight_profile)
	tactical_view.ew_mix_toggled.connect(_set_salvo_ew_mix)
	tactical_view.weapon_requested.connect(_execute_tactical_weapon)
	tactical_view.counter_missile_requested.connect(_fire_counter_missile)
	tactical_view.counter_missile_hover_changed.connect(_on_counter_missile_hover_changed)
	column.add_child(tactical_view)
	_station_views["TACTICAL"] = tactical_view

	var ew_view: EWStation = EWStation.new()
	ew_view.sensor_mode_toggled.connect(_toggle_sensor_mode)
	ew_view.decoy_deploy_requested.connect(_deploy_ew_decoy)
	ew_view.transponder_scan_requested.connect(_scan_selected_transponder)
	column.add_child(ew_view)
	_station_views["EW"] = ew_view

	var astro_view: AstrogatorStation = AstrogatorStation.new()
	astro_view.aspect_requested.connect(_order_present_aspect)
	astro_view.roll_ship_requested.connect(_order_roll_ship)
	astro_view.intercept_course_requested.connect(_order_intercept_course)
	astro_view.intercept_preview_changed.connect(_on_astrogator_preview_changed)
	astro_view.grav_drive_toggled.connect(_toggle_grav_drive)
	column.add_child(astro_view)
	_station_views["ASTROGATOR"] = astro_view

	var comms_view: FlagCommsStation = FlagCommsStation.new()
	comms_view.escort_stance_selected.connect(_set_escort_stance)
	comms_view.tf_directive_selected.connect(_set_allied_tf_directive)
	comms_view.tf_focus_toggled.connect(_toggle_focused_tf)
	comms_view.marine_boarding_requested.connect(_dispatch_marine_boarding)
	column.add_child(comms_view)
	_station_views["FLAG COMMS"] = comms_view

	var eng_view: EngineeringStation = EngineeringStation.new()
	eng_view.power_posture_selected.connect(_set_power_posture)
	eng_view.sidewall_boost_requested.connect(_order_sidewall_boost)
	eng_view.damage_control_toggled.connect(_toggle_damage_control)
	eng_view.tube_repair_toggled.connect(_toggle_tube_repair)
	eng_view.reactor_overdrive_toggled.connect(_toggle_reactor_overdrive)
	column.add_child(eng_view)
	_station_views["ENGINEERING"] = eng_view


func _on_counter_missile_hover_changed(hovered: bool) -> void:
	if _holotank == null:
		return
	if hovered and _combat_controller != null:
		var pic_cm: Dictionary = _combat_controller.get_bridge_tactical_picture()
		for s_cm in pic_cm.get("salvos", []):
			if not bool(s_cm.get("is_friendly", false)) and str(s_cm.get("kind_name", "")) == "STRIKE":
				_holotank.set_selected_contact("salvo:" + str(s_cm.get("salvo_id", "")))
				break
	elif not hovered and _selected_contact != "inbound_salvo":
		_holotank.set_selected_contact(_selected_contact)


func _on_astrogator_preview_changed(active: bool, course_id: String) -> void:
	if _holotank != null:
		_holotank.set_intercept_preview(active or _selected_station == "ASTROGATOR", course_id)


func _build_stations(parent: VBoxContainer) -> void:
	var panel: PanelContainer = _make_panel()
	panel.custom_minimum_size.y = 50.0
	parent.add_child(panel)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	row.add_child(_make_label("BRIDGE STATIONS", 11, COLOR_MUTED))

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	for station in ["ASTROGATOR", "TACTICAL", "EW", "FLAG COMMS", "ENGINEERING"]:
		var station_button: Button = _make_button(station, COLOR_FRIENDLY)
		station_button.custom_minimum_size = Vector2(142.0, 34.0)
		station_button.pressed.connect(_select_station.bind(station))
		row.add_child(station_button)
		_station_buttons[station] = station_button


const SubspaceBriefingScript = preload("res://scripts/subspace_briefing_modal.gd")
const CaledonVictoryScript = preload("res://scripts/caledon_victory_modal.gd")

func _build_briefing_overlay() -> void:
	var camp_b: Node = get_node_or_null("/root/CampaignState")
	var mid: String = (
		str(camp_b.active_mission_id)
		if (camp_b != null and not str(camp_b.active_mission_id).is_empty())
		else "mission_01"
	)
	var modal = SubspaceBriefingScript.new(mid)
	_briefing_overlay = modal
	add_child(_briefing_overlay)
	modal.command_assumed.connect(_begin_mission)
	modal.start_briefing(_audio != null and _audio.is_muted())


func _build_debriefing_overlay() -> void:
	_debriefing_overlay = _make_modal_backdrop()
	_debriefing_overlay.visible = false
	add_child(_debriefing_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_debriefing_overlay.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(640.0, 0.0)
	card.add_theme_stylebox_override(
		"panel",
		_make_style(Color(0.024, 0.05, 0.088, 0.98), COLOR_PREDICTION, 10, 22)
	)
	center.add_child(card)

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)

	_debrief_kicker_label = _make_label("AFTER-ACTION DEBRIEFING  ·  MISSION 01", 11, COLOR_MUTED)
	col.add_child(_debrief_kicker_label)
	_debrief_title_label = _make_label("", 19, COLOR_FRIENDLY)
	col.add_child(_debrief_title_label)
	col.add_child(HSeparator.new())

	_debrief_body_label = _make_label("", 11, COLOR_TEXT)
	_debrief_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_debrief_body_label)

	col.add_child(HSeparator.new())
	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	btn_row.alignment = BoxContainer.ALIGNMENT_END

	var inspect_btn: Button = _make_button("INSPECT HOLOTANK", COLOR_MUTED)
	inspect_btn.custom_minimum_size = Vector2(160.0, 38.0)
	inspect_btn.pressed.connect(func() -> void: _debriefing_overlay.visible = false)
	btn_row.add_child(inspect_btn)

	var replay_btn: Button = _make_button("REPLAY MISSION", COLOR_MUTED)
	replay_btn.custom_minimum_size = Vector2(150.0, 38.0)
	replay_btn.pressed.connect(func() -> void: _restart_mission(true))
	btn_row.add_child(replay_btn)

	var debrief_sector_btn: Button = _make_button("SECTOR MAP →", COLOR_FRIENDLY)
	debrief_sector_btn.custom_minimum_size = Vector2(150.0, 38.0)
	debrief_sector_btn.pressed.connect(
		func() -> void:
			_debriefing_overlay.visible = false
			_open_sector_map(true)
	)
	btn_row.add_child(debrief_sector_btn)
	col.add_child(btn_row)

	var v_modal = CaledonVictoryScript.new()
	_victory_comm_overlay = v_modal
	v_modal.replay_requested.connect(func() -> void: _restart_mission(true))
	v_modal.sector_map_requested.connect(func() -> void: _open_sector_map(true))
	add_child(_victory_comm_overlay)


func _make_modal_backdrop() -> ColorRect:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color(0.008, 0.018, 0.036, 0.84)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	return backdrop


func _begin_mission() -> void:
	if _briefing_overlay != null and _briefing_overlay.has_method("stop_briefing"):
		_briefing_overlay.stop_briefing()
	elif _briefing_overlay != null:
		_briefing_overlay.visible = false
	_paused = false
	_pause_button.text = "PAUSE"
	var m_tag: String = _mission_display_tag()
	_set_status("%s UNDERWAY  ·  Select Bridge Stations below to issue orders." % m_tag, COLOR_FRIENDLY)
	var camp_b: Node = get_node_or_null("/root/CampaignState")
	if camp_b != null and camp_b.has_method("get_commander"):
		var prof = camp_b.get_commander()
		if prof != null:
			_show_officer_callout(
				"XO",
				"Bridge is yours, %s — %s on deck (%s: %s)." % [
					prof.get_salutation(),
					prof.get_full_title(),
					prof.get_style_title(),
					prof.get_style_perk_short()
				],
				prof.get_style_accent()
			)


func _show_debriefing() -> void:
	if _debrief_kicker_label != null:
		_debrief_kicker_label.text = "AFTER-ACTION DEBRIEFING  ·  " + _mission_display_tag()
	if _pause_button != null:
		_pause_button.disabled = true
		_pause_button.text = "ENDED"
	_debrief_header_button.visible = true
	var out_str: String = _combat_controller.outcome
	var sim_s: int = int(_combat_controller.engine.sim_time)
	var flag = _combat_controller.engine.get_unit(_combat_controller.flagship_id)
	var h_pct: float = (flag.hull_hp / maxf(1.0, flag.max_hull_hp)) * 100.0 if flag != null else 0.0
	var p_pct: float = (flag.port_sidewall_hp / maxf(1.0, flag.max_sidewall_hp)) * 100.0 if flag != null else 0.0
	var s_pct: float = (flag.starboard_sidewall_hp / maxf(1.0, flag.max_sidewall_hp)) * 100.0 if flag != null else 0.0
	var camp_c: Node = get_node_or_null("/root/CampaignState")
	if camp_c != null:
		# Record hard intelligence for any enemy vessels boarded by Marines during this mission
		if camp_c.has_method("record_boarded_intel"):
			for uid_b in _combat_controller.engine.units:
				var ub = _combat_controller.engine.units[uid_b]
				if ub != null and ub.boarded and ub.ship_data != null:
					camp_c.record_boarded_intel(
						str(ub.ship_data.ship_id),
						str(ub.ship_data.primary_missile_id),
						str(ub.ship_data.counter_missile_id)
					)
		var rec_out: String = "VICTORY" if (out_str == "VICTORY" or out_str == "PARTIAL_VICTORY") else out_str
		if _combat_controller.mission_id == "M09":
			var st_u9 = _combat_controller.engine.get_unit("odp_caldera")
			var st_cap9: bool = st_u9 != null and (st_u9.boarded or st_u9.get_status_name() == "SURRENDERED")
			var lhas_alive9: int = 0
			for lid9 in ["centurion", "bulwark"]:
				var lu9 = _combat_controller.engine.get_unit(lid9)
				if lu9 != null and lu9.is_alive():
					lhas_alive9 += 1
			camp_c.record_mission_09_result(out_str, st_cap9, lhas_alive9, float(sim_s))
		elif _combat_controller.mission_id == "M08":
			var sov_u = _combat_controller.engine.get_unit("sovereign")
			var sov_alive: bool = sov_u != null and sov_u.is_alive()
			var tf144_lost: int = 0
			for tf_uid in ["sovereign", "defiant", "tempest", "sentinel", "corsair"]:
				var tfu = _combat_controller.engine.get_unit(tf_uid)
				if tfu == null or not tfu.is_alive():
					tf144_lost += 1
			camp_c.record_mission_08_result(out_str, sov_alive, tf144_lost, float(sim_s))
		elif _combat_controller.mission_id == "M07":
			var m07_kills: int = 0
			for uid_m7 in _combat_controller.engine.units:
				var um7 = _combat_controller.engine.units[uid_m7]
				if um7.iff == 3 and (um7.get_status_name() == "DESTROYED" or um7.get_status_name() == "SURRENDERED"):
					m07_kills += 1
			camp_c.record_mission_07_result(out_str, m07_kills, float(sim_s))
		elif _combat_controller.mission_id == "M06":
			var v_st6: Dictionary = _combat_controller.get_vip_status()
			camp_c.record_mission_06_result(
				out_str,
				bool(v_st6.get("extracted", false)),
				bool(v_st6.get("mandatory_target_neutralized", false)),
				bool(v_st6.get("mandatory_target_boarded", false)),
				int(v_st6.get("lacs_neutralized", 0)),
				float(sim_s)
			)
		elif _combat_controller.mission_id == "M05":
			var v_st: Dictionary = _combat_controller.get_vip_status()
			var m05_kills: int = 0
			for uid_m5 in _combat_controller.engine.units:
				var um5 = _combat_controller.engine.units[uid_m5]
				if um5.iff == 3 and um5.is_neutralized():
					m05_kills += 1
			camp_c.record_mission_05_result(out_str, bool(v_st.get("extracted", false)), _combat_controller.engine.intel_captured, m05_kills, float(sim_s))
		elif _combat_controller.mission_id == "M04":
			var c_st: Dictionary = _combat_controller.get_convoy_status()
			var m04_kills: int = 0
			for uid_m4 in _combat_controller.engine.units:
				var um4 = _combat_controller.engine.units[uid_m4]
				if um4.iff == 3 and um4.is_neutralized():
					m04_kills += 1
			camp_c.record_mission_04_result(out_str, int(c_st.get("extracted", 0)), m04_kills, float(sim_s))
		elif _combat_controller.mission_id == "M03":
			var gb = _combat_controller.engine.get_unit("gate_bastion")
			var m03_kills: int = 0
			for uid_m3 in _combat_controller.engine.units:
				var um3 = _combat_controller.engine.units[uid_m3]
				if um3.iff == 3 and uid_m3 != "gate_bastion" and um3.is_neutralized():
					m03_kills += 1
			camp_c.record_mission_03_result(rec_out, gb != null and gb.get_status_name() == "DESTROYED", m03_kills, float(sim_s))
		elif _combat_controller.mission_id == "M02A":
			var anv = _combat_controller.engine.get_unit("anvil_station")
			var hf = _combat_controller.engine.get_unit("hammerfall")
			var hf_crippled: bool = (
				hf != null
				and (
					hf.get_status_name() == "DESTROYED"
					or hf.get_status_name() == "SURRENDERED"
					or (hf.hull_hp / maxf(1.0, hf.max_hull_hp)) <= 0.50
				)
			)
			camp_c.record_mission_02a_result(rec_out, anv != null and anv.get_status_name() == "DESTROYED", hf_crippled, float(sim_s))
		elif _combat_controller.mission_id == "M02B":
			var qs = _combat_controller.engine.get_unit("qship")
			var rec_02b: String = "ESCAPED" if out_str == "FAILED" else rec_out
			camp_c.record_mission_02b_result(rec_02b, qs != null and qs.get_status_name() == "SURRENDERED", _combat_controller.engine.neutral_roe_violations > 0, float(sim_s))
		else:
			camp_c.record_mission_01_result(rec_out, _combat_controller.engine.intel_captured, float(sim_s))

	if out_str == "VICTORY":
		_debrief_title_label.text = "%s — DECISIVE VICTORY" % _combat_controller.mission_title
		_debrief_title_label.add_theme_color_override("font_color", COLOR_FRIENDLY)
	elif out_str == "PARTIAL_VICTORY":
		_debrief_title_label.text = "%s — TACTICAL VICTORY (PARTIAL INTEL)" % _combat_controller.mission_title
		_debrief_title_label.add_theme_color_override("font_color", COLOR_PREDICTION)
	elif out_str == "ESCAPED":
		_debrief_title_label.text = "%s — TACTICAL WITHDRAWAL (HYPERED OUT)" % _combat_controller.mission_title
		_debrief_title_label.add_theme_color_override("font_color", COLOR_PREDICTION)
	else:
		_debrief_title_label.text = "%s — MISSION FAILED" % _combat_controller.mission_title
		_debrief_title_label.add_theme_color_override("font_color", COLOR_ALERT)

	var lines: Array[String] = [
		"ENGAGEMENT TIME:  T+%02d:%02d" % [sim_s / 60, sim_s % 60],
		"OUTCOME:  %s" % _combat_controller.outcome_reason,
		"FLAGSHIP INTEGRITY:  Hull %.0f%%  ·  Port SW %.0f%%  ·  Stbd SW %.0f%%" % [h_pct, p_pct, s_pct],
		"NEUTRAL ROE VIOLATIONS:  %d" % _combat_controller.engine.neutral_roe_violations,
		"",
		"FORCE STATUS:"
	]
	for uid in _combat_controller.engine.units:
		var u = _combat_controller.engine.units[uid]
		var uh: float = (u.hull_hp / maxf(1.0, u.max_hull_hp)) * 100.0
		lines.append("• %s [%s]: %s (Hull %.0f%%)" % [u.display_name, u.get_iff_name(), u.get_status_name(), uh])
	if camp_c != null and camp_c.has_method("get_mission_consequence_lines"):
		var cons_lines: Array[String] = camp_c.get_mission_consequence_lines(_combat_controller.mission_id, out_str)
		if not cons_lines.is_empty():
			lines.append("")
			lines.append("CAMPAIGN CONSEQUENCES:")
			for cl in cons_lines:
				lines.append(cl)
	var summary_txt: String = "\n".join(lines)
	_debrief_body_label.text = summary_txt
	var is_muted: bool = _audio != null and _audio.is_muted()
	if (out_str == "VICTORY" or out_str == "PARTIAL_VICTORY" or out_str == "ESCAPED") and is_instance_valid(_victory_comm_overlay):
		if _combat_controller.mission_id == "M09" and (out_str == "VICTORY" or out_str == "PARTIAL_VICTORY") and _victory_comm_overlay.has_method("start_phoenix_debrief_call"):
			var st_u9d = _combat_controller.engine.get_unit("odp_caldera")
			var st_cap9d: bool = st_u9d != null and (st_u9d.boarded or st_u9d.get_status_name() == "SURRENDERED")
			var lhas_alive9d: int = 0
			for lid9d in ["centurion", "bulwark"]:
				var lu9d = _combat_controller.engine.get_unit(lid9d)
				if lu9d != null and lu9d.is_alive():
					lhas_alive9d += 1
			_victory_comm_overlay.start_phoenix_debrief_call(out_str == "VICTORY", st_cap9d, lhas_alive9d, summary_txt, is_muted)
			return
		elif _combat_controller.mission_id == "M08" and (out_str == "VICTORY" or out_str == "PARTIAL_VICTORY") and _victory_comm_overlay.has_method("start_new_geneva_debrief_call"):
			var tf144_lost_d: int = 0
			for tf_uid_d in ["sovereign", "defiant", "tempest", "sentinel", "corsair"]:
				var tfu_d = _combat_controller.engine.get_unit(tf_uid_d)
				if tfu_d == null or not tfu_d.is_alive():
					tf144_lost_d += 1
			_victory_comm_overlay.start_new_geneva_debrief_call(out_str == "VICTORY", tf144_lost_d, summary_txt, is_muted)
			return
		elif _combat_controller.mission_id == "M07" and (out_str == "VICTORY" or out_str == "PARTIAL_VICTORY") and _victory_comm_overlay.has_method("start_broken_forge_debrief_call"):
			var m07_k_d: int = 0
			for uid_m7d in _combat_controller.engine.units:
				var um7d = _combat_controller.engine.units[uid_m7d]
				if um7d.iff == 3 and (um7d.get_status_name() == "DESTROYED" or um7d.get_status_name() == "SURRENDERED"):
					m07_k_d += 1
			_victory_comm_overlay.start_broken_forge_debrief_call(out_str == "VICTORY", m07_k_d, summary_txt, is_muted)
			return
		elif _combat_controller.mission_id == "M06" and out_str == "VICTORY" and _victory_comm_overlay.has_method("start_twilight_debrief_call"):
			var v_st6_d: Dictionary = _combat_controller.get_vip_status()
			_victory_comm_overlay.start_twilight_debrief_call(bool(v_st6_d.get("mandatory_target_boarded", false)), summary_txt, is_muted)
			return
		elif _combat_controller.mission_id == "M05" and out_str == "VICTORY" and _victory_comm_overlay.has_method("start_witness_debrief_call"):
			_victory_comm_overlay.start_witness_debrief_call(_combat_controller.engine.intel_captured, summary_txt, is_muted)
			return
		elif _combat_controller.mission_id == "M04" and (out_str == "VICTORY" or out_str == "PARTIAL_VICTORY") and _victory_comm_overlay.has_method("start_lifeline_debrief_call"):
			var c_m04: Dictionary = _combat_controller.get_convoy_status()
			_victory_comm_overlay.start_lifeline_debrief_call(out_str == "VICTORY", int(c_m04.get("extracted", 0)), summary_txt, is_muted)
			return
		elif _combat_controller.mission_id == "M03" and _victory_comm_overlay.has_method("start_glaive_debrief_call"):
			_victory_comm_overlay.start_glaive_debrief_call(out_str == "VICTORY", summary_txt, is_muted)
			return
		elif _combat_controller.mission_id == "M02B" and (out_str == "VICTORY" or out_str == "PARTIAL_VICTORY") and _victory_comm_overlay.has_method("start_ghost_trail_debrief_call"):
			_victory_comm_overlay.start_ghost_trail_debrief_call(out_str == "VICTORY", summary_txt, is_muted)
			return
		elif _combat_controller.mission_id == "M02A" and _victory_comm_overlay.has_method("start_starfall_debrief_call"):
			_victory_comm_overlay.start_starfall_debrief_call(out_str == "VICTORY", summary_txt, is_muted)
			return
		elif _combat_controller.mission_id == "M01" and (out_str == "VICTORY" or out_str == "PARTIAL_VICTORY") and _victory_comm_overlay.has_method("start_victory_call"):
			if _action_window != null and _action_window.has_method("consume_combat_cues"):
				_action_window.consume_combat_cues([{"cue": "ORBITAL_APPROACH"}])
			_victory_comm_overlay.start_victory_call(_combat_controller.engine.intel_captured, summary_txt, is_muted)
			return
	_debriefing_overlay.visible = true


func _mission_display_tag() -> String:
	# "M02B" -> "MISSION 02B" (derived from the loaded MissionScenario)
	if _combat_controller == null:
		return "MISSION"
	var raw: String = str(_combat_controller.mission_id)
	return ("MISSION " + raw.substr(1)) if raw.begins_with("M") else raw


func _get_loaded_campaign_mission_id() -> String:
	if _combat_controller != null:
		match str(_combat_controller.mission_id):
			"M01":
				return "mission_01"
			"M02A":
				return "mission_02a"
			"M02B":
				return "mission_02b"
			"M03":
				return "mission_03"
			"M04":
				return "mission_04"
			"M05":
				return "mission_05"
			"M06":
				return "mission_06"
			"M07":
				return "mission_07"
			"M08":
				return "mission_08"
			"M09":
				return "mission_09"
	var camp: Node = get_node_or_null("/root/CampaignState")
	return str(camp.active_mission_id) if camp != null else "mission_01"


func _restart_mission(replay_current: bool = false) -> void:
	if replay_current:
		var camp: Node = get_node_or_null("/root/CampaignState")
		if camp != null:
			camp.active_mission_id = _get_loaded_campaign_mission_id()
	_session.reset()
	_refresh_alert_button()
	_debrief_shown = false
	_debriefing_overlay.visible = false
	if is_instance_valid(_victory_comm_overlay) and _victory_comm_overlay.has_method("stop_call"):
		_victory_comm_overlay.stop_call()
	if is_instance_valid(_briefing_overlay):
		if _briefing_overlay.has_method("stop_briefing"):
			_briefing_overlay.stop_briefing()
		_briefing_overlay.queue_free()
	_debrief_header_button.visible = false
	_selected_contact = ""
	_focused_tf_id = ""
	_selected_station = "ASTROGATOR"
	_selected_speed = "1x"
	_time_multiplier = 1.0
	_paused = true
	_pause_button.disabled = false
	_pause_button.text = "RESUME"
	_reset_immersion_trackers()
	_engine_reported_salvos.clear()
	_engine_active_course_label = ""
	_engine_cic_seen = 0
	# Reload the combat controller BEFORE _sync_all_ui() so the previous mission's
	# concluded outcome cannot immediately re-trigger _show_debriefing().
	load_scenario(_create_active_scenario())
	var m_short: String = _mission_display_tag()
	_prototype_tag_label.add_theme_color_override("font_color", COLOR_MUTED)
	_sync_all_ui()
	_build_briefing_overlay()
	_set_status("%s READY  ·  T+00:00" % m_short, COLOR_FRIENDLY)


func _build_footer(parent: VBoxContainer) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)

	_order_status = _make_label(
		"READY  ·  Select a contact to inspect its delayed track.",
		11,
		COLOR_MUTED
	)
	_order_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_order_status.clip_text = true
	_order_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(_order_status)
	_prototype_tag_label = _make_label(
		"PROTOTYPE  ·  LAYERED DEFENSE  ·  MISSION 01",
		10,
		COLOR_MUTED
	)
	row.add_child(_prototype_tag_label)

	_cic_log_button = _make_button("CIC LOG (0)", COLOR_GHOST)
	_cic_log_button.custom_minimum_size = Vector2(96.0, 24.0)
	_cic_log_button.tooltip_text = "Toggle timestamped Captain's Tactical CIC Event Log."
	_cic_log_button.pressed.connect(_toggle_cic_log)
	row.add_child(_cic_log_button)

	# Collapsible floating CIC Event Log Drawer (#7)
	_cic_log_panel = PanelContainer.new()
	_cic_log_panel.visible = false
	_cic_log_panel.anchor_left = 0.56
	_cic_log_panel.anchor_right = 0.99
	_cic_log_panel.anchor_top = 0.52
	_cic_log_panel.anchor_bottom = 0.93
	_cic_log_panel.add_theme_stylebox_override("panel", _make_style(Color(0.02, 0.035, 0.058, 0.96), COLOR_GHOST, 6, 8))
	var log_col: VBoxContainer = VBoxContainer.new()
	log_col.add_theme_constant_override("separation", 4)
	_cic_log_panel.add_child(log_col)
	var log_hdr: HBoxContainer = HBoxContainer.new()
	var log_title: Label = _make_label("CAPTAIN'S TACTICAL CIC LOG", 11, COLOR_GHOST)
	log_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_hdr.add_child(log_title)
	var log_close: Button = _make_button("CLOSE", COLOR_MUTED)
	log_close.custom_minimum_size = Vector2(58.0, 22.0)
	log_close.pressed.connect(_toggle_cic_log)
	log_hdr.add_child(log_close)
	log_col.add_child(log_hdr)
	_cic_log_text = RichTextLabel.new()
	_cic_log_text.bbcode_enabled = false
	_cic_log_text.scroll_following = true
	_cic_log_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cic_log_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cic_log_text.add_theme_font_size_override("normal_font_size", 10)
	_cic_log_text.add_theme_color_override("default_color", COLOR_TEXT)
	log_col.add_child(_cic_log_text)
	add_child(_cic_log_panel)


func _make_panel() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_PANEL, COLOR_PANEL_EDGE, 8, 9)
	)
	_bridge_panels.append(panel)
	return panel


func _make_label(text: String, font_size: int, color: Color) -> Label:
	return BridgeUIHelpersRef.make_label(text, font_size, color)


func _make_button(text: String, accent: Color) -> Button:
	return BridgeUIHelpersRef.make_button(text, accent)


func _make_style(
	fill: Color,
	border: Color,
	radius: int,
	padding: int
) -> StyleBoxFlat:
	return BridgeUIHelpersRef.make_style(fill, border, radius, padding)


func _on_target_clicked(contact_id: String) -> void:
	if _audio != null:
		_audio.play_click()
	if contact_id.begins_with("tf:"):
		_toggle_focused_tf(contact_id.substr(3))
		return
	_select_contact(contact_id)


func _update_engine_inspector(info: Dictionary) -> void:
	if not info.get("valid", false) or _detail_title == null:
		return
	var kind: String = str(info.get("kind", ""))
	if kind == "BODY":
		_detail_title.text = "%s (PLANETARY BODY)" % str(info["display_name"]).to_upper()
		_detail_title.add_theme_color_override("font_color", COLOR_FRIENDLY)
		_detail_range.text = "Range: %.1f lm · Orbital Destination" % float(info["distance_lm"])
		_detail_age.text = str(info.get("notes", "Planetary orbit"))
		_detail_quality.text = "Astrogator ready to plot orbital approach."
		_detail_note.text = "Open ASTROGATOR and click PLOT ORBIT (or Direct Intercept) to fly to this planet."
	elif kind == "SALVO":
		_detail_title.text = "%s SALVO [%s] (×%d)" % [str(info["salvo_kind"]), str(info["salvo_id"]), int(info["active_count"])]
		_detail_title.add_theme_color_override("font_color", COLOR_FRIENDLY if bool(info["is_friendly"]) else COLOR_ALERT)
		_detail_range.text = "Target: %s · %.2f lm" % [str(info["target_unit_id"]), float(info["distance_lm"])]
		_detail_age.text = (
			"TOO CLOSE FOR CM (< 0.45 lm) — TERMINAL PD ONLY"
			if bool(info.get("too_close_for_cm", false))
			else ("CM Intercept Ready" if bool(info["can_cm"]) else "Tracking Active Salvo")
		)
		_detail_quality.text = "Launcher: %s" % str(info["launcher_id"])
		_detail_note.text = "Issue Counter-Missile order to intercept this salvo independently."
	else:
		var st_name: String = str(info["status_name"])
		var dn_txt: String = str(info["display_name"])
		var hc_tag: String = "(%s)" % str(info["hull_class"])
		_detail_title.text = dn_txt if dn_txt.ends_with(hc_tag) else "%s %s" % [dn_txt, hc_tag]
		var t_col: Color = COLOR_ALERT if str(info["iff_name"]) == "HOSTILE" else COLOR_FRIENDLY
		if st_name == "SURRENDERED":
			t_col = COLOR_PREDICTION
		elif st_name == "DESTROYED" or st_name == "HYPERED_OUT":
			t_col = COLOR_MUTED
		_detail_title.add_theme_color_override("font_color", t_col)
		_detail_range.text = "Range: %.1f lm · IFF: %s" % [float(info["distance_lm"]), str(info["iff_name"])]
		_detail_age.text = "Status: %s · Hull %.0f%%" % [st_name, float(info["hull_pct"])]
		var d_state: String = str(info.get("drive_state", "ONLINE"))
		if d_state == "SPINNING_UP":
			var rem_s: float = float(info.get("wedge_spinup_remaining", 0.0))
			_detail_quality.text = "WEDGE SPINNING UP (%s) · Sidewalls OFFLINE" % _format_duration(rem_s)
		elif d_state == "OFFLINE":
			_detail_quality.text = "GRAV-DRIVE OFFLINE · Sidewalls OFFLINE"
		else:
			_detail_quality.text = "Sidewalls: Port %.0f%% / Stbd %.0f%%" % [float(info["port_sw_pct"]), float(info["stbd_sw_pct"])]
		match st_name:
			"SURRENDERED":
				_detail_note.text = "Struck colors — dispatch Marines via FLAG COMMS to capture intel."
			"DESTROYED":
				_detail_note.text = "Contact destroyed."
			"HYPERED_OUT":
				_detail_note.text = "Contact escaped via hyper translation."
			"DISENGAGING":
				_detail_note.text = "Breaking off and spooling hyper generator — engage before it escapes!"
			_:
				if bool(info.get("roe_protected", false)):
					_detail_note.text = (
						"Transponder verified authentic — HOLD FIRE (ROE protected)."
						if bool(info.get("transponder_scanned", false))
						else "ROE Protected — scan transponder before engaging."
					)
				else:
					_detail_note.text = "Weapons free within missile envelope."


func _select_contact(contact_id: String) -> void:
	_selected_contact = contact_id
	var info: Dictionary = _combat_controller.select_contact(contact_id)
	if _holotank != null:
		_holotank.set_selected_contact(contact_id)
	_update_engine_inspector(info)
	_refresh_combat_engine_ui()


func _toggle_alert() -> void:
	_session.toggle_alert_state()
	if _audio != null:
		if _session.is_battle_stations():
			_audio.play_battle_stations()
			_audio.play_voice("xo_battle_stations", true)
			_show_officer_callout("XO", "GENERAL QUARTERS — BATTLE STATIONS, ALL HANDS!", COLOR_ALERT)
		else:
			_audio.play_click()
			_audio.play_voice("xo_cruise")
			_show_officer_callout("XO", "SECURE FROM BATTLE STATIONS — CRUISE CONDITION", COLOR_FRIENDLY)
	_refresh_alert_button()
	if not _session.is_battle_stations() and _selected_station == "TACTICAL":
		_select_station("ASTROGATOR")
	else:
		_refresh_station_buttons()
	if _combat_controller != null:
		_refresh_combat_engine_ui()


func _refresh_alert_button() -> void:
	_alert_state = (
		"BATTLE STATIONS"
		if _session.is_battle_stations()
		else "CRUISE CONDITION"
	)
	_alert_button.text = _alert_state
	var alert_color: Color = COLOR_ALERT if _alert_state == "BATTLE STATIONS" else COLOR_FRIENDLY
	_alert_button.add_theme_stylebox_override(
		"normal",
		_make_style(Color(0.045, 0.085, 0.13), alert_color, 6, 9)
	)
	_alert_button.add_theme_stylebox_override(
		"hover",
		_make_style(Color(0.075, 0.13, 0.19), alert_color, 6, 9)
	)
	_set_status("ALERT STATE  ·  " + _alert_state, alert_color)


func _set_speed(speed: String) -> void:
	_selected_speed = speed
	match speed:
		"1x":
			_time_multiplier = 1.0
		"4x":
			_time_multiplier = 4.0
		"10x":
			_time_multiplier = 10.0
		"20x":
			_time_multiplier = 20.0
		"50x":
			_time_multiplier = 50.0
		"100x":
			_time_multiplier = 100.0
	_refresh_speed_buttons()
	_set_status("TIME COMPRESSION  ·  %s" % speed, COLOR_MUTED)


func _refresh_speed_buttons() -> void:
	for speed in _speed_buttons:
		var button: Button = _speed_buttons[speed]
		var selected: bool = speed == _selected_speed
		var accent: Color = COLOR_FRIENDLY if selected else COLOR_PANEL_EDGE
		var fill: Color = Color(0.10, 0.16, 0.21) if selected else Color(0.045, 0.085, 0.13)
		button.add_theme_stylebox_override(
			"normal",
			_make_style(fill, accent, 6, 9)
		)


func _toggle_sensor_mode() -> void:
	var CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
	var flag = _combat_controller.engine.get_unit(_combat_controller.flagship_id)
	if flag != null:
		var next_mode: int = CombatUnitRef.SensorMode.PASSIVE if flag.sensor_mode == CombatUnitRef.SensorMode.ACTIVE else CombatUnitRef.SensorMode.ACTIVE
		_combat_controller.issue_sensor_mode(next_mode)
		_set_status("SENSORS SWITCHED TO %s" % ("ACTIVE" if next_mode == CombatUnitRef.SensorMode.ACTIVE else "PASSIVE"), COLOR_PREDICTION)
		_refresh_combat_engine_ui()


func _toggle_auto_pause() -> void:
	_session.toggle_auto_pause_on_salvo_warning()
	_refresh_auto_pause_button()


func _refresh_auto_pause_button() -> void:
	if _auto_pause_button == null:
		return
	var enabled: bool = _session.auto_pause_on_salvo_warning
	_auto_pause_button.text = "AUTO-PAUSE: ON" if enabled else "AUTO-PAUSE: OFF"
	var accent: Color = COLOR_PREDICTION if enabled else COLOR_PANEL_EDGE
	_auto_pause_button.add_theme_stylebox_override(
		"normal",
		_make_style(Color(0.045, 0.085, 0.13), accent, 6, 7)
	)


func _order_sidewall_boost() -> void:
	var res: Dictionary = _combat_controller.issue_sidewall_boost()
	if res.get("ok", false):
		if _audio != null:
			_audio.play_click()
		_show_officer_callout("ENGINEERING", "SIDEWALL CAPACITOR BOOST — +38 HP ROUTED TO SHIELDS!", COLOR_GHOST)
	else:
		_set_status(str(res.get("reason", "BOOST UNAVAILABLE")), COLOR_MUTED)
	_refresh_combat_engine_ui()


func _toggle_damage_control() -> void:
	var res: Dictionary = _combat_controller.toggle_damage_control()
	if res.get("ok", false):
		if _audio != null:
			_audio.play_click()
		_show_officer_callout("ENGINEERING", "DAMAGE CONTROL TEAMS DISPATCHED!" if bool(res.get("active", false)) else "DAMAGE CONTROL STOOD DOWN.", COLOR_FRIENDLY)
	_refresh_combat_engine_ui()


func _toggle_tube_repair() -> void:
	if _combat_controller == null:
		return
	var res: Dictionary = _combat_controller.toggle_tube_repair()
	if res.get("ok", false):
		if _audio != null:
			_audio.play_click()
		var msg: String = (
			"ORDNANCE REPAIR TEAMS DISPATCHED TO DAMAGED MISSILE TUBES!"
			if bool(res.get("active", false))
			else "MISSILE TUBE REPAIR CREWS STOOD DOWN."
		)
		_show_officer_callout("ENGINEERING", msg, COLOR_FRIENDLY)
		_set_status(msg, COLOR_FRIENDLY)
	else:
		_set_status(str(res.get("reason", "MISSILE TUBES NOMINAL")), COLOR_MUTED)
	_refresh_combat_engine_ui()


func _toggle_reactor_overdrive() -> void:
	var res: Dictionary = _combat_controller.toggle_reactor_overdrive()
	if res.get("ok", false):
		if _audio != null:
			_audio.play_click()
		_show_officer_callout("ENGINEERING", "REACTOR OVERDRIVE ENGAGED!" if bool(res.get("active", false)) else "REACTOR OVERDRIVE DISENGAGED.", COLOR_PREDICTION)
	_refresh_combat_engine_ui()


func _order_intercept_course(target_course: int) -> void:
	var CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
	var flag_id: String = _combat_controller.flagship_id
	var flag_pos: Vector2 = _combat_controller.engine.get_unit_position_lm(flag_id)
	var tgt_pos: Vector2 = flag_pos + Vector2(3.0, 0.0)
	var tgt_name: String = "COURSE"
	var is_body_tgt: bool = false
	if target_course == InterceptCourse.ORBIT_CALEDON:
		var bid_o: String = _selected_contact.substr(5) if _selected_contact.begins_with("body:") else ""
		var orb_gate: Dictionary = _combat_controller.can_plot_mission_orbit(bid_o)
		if not bool(orb_gate.get("ok", false)):
			_set_status(str(orb_gate.get("reason", "DEFEAT ALL HOSTILES BEFORE PLOTTING ORBIT")), COLOR_ALERT)
			return
		var o_res: Dictionary = _combat_controller.issue_orbit_body(bid_o)
		if o_res.get("ok", false):
			var b_nm: String = str(o_res.get("body_name", "ORBIT"))
			_engine_active_course_label = "ORBITAL APPROACH -> %s" % b_nm
			if _audio != null:
				_audio.play_click()
			_show_officer_callout("HELM", "ORBITAL APPROACH PLOTTED -> %s!" % b_nm.to_upper(), COLOR_FRIENDLY)
			_set_status("ASTROGATOR PLOTTED ORBITAL APPROACH -> %s" % b_nm, COLOR_FRIENDLY)
			if _action_window != null and _action_window.has_method("consume_combat_cues"):
				_action_window.consume_combat_cues([{"cue": "TASK_FORCE_CRUISE"}])
			_refresh_combat_engine_ui()
		else:
			_set_status(str(o_res.get("reason", "SELECT A PLANET TO PLOT ORBIT")), COLOR_MUTED)
		return
	if _selected_contact.begins_with("body:"):
		var bi_sel: Dictionary = _combat_controller.get_body_world_pos_lm(_selected_contact.substr(5))
		if bi_sel.get("found", false):
			tgt_pos = bi_sel["world_lm"]
			tgt_name = str(bi_sel["name"])
			is_body_tgt = true
	elif not _selected_contact.is_empty() and not _selected_contact.begins_with("salvo:") and _combat_controller.engine.units.has(_selected_contact):
		tgt_pos = _combat_controller.engine.get_unit_position_lm(_selected_contact)
		tgt_name = _combat_controller.engine.get_unit(_selected_contact).display_name
	var rel: Vector2 = tgt_pos - flag_pos
	var dir_v: Vector2 = rel.normalized() if rel.length() > 0.05 else Vector2.RIGHT
	var perp_v: Vector2 = Vector2(-dir_v.y, dir_v.x)

	var has_tgt: bool = (not is_body_tgt) and not _selected_contact.is_empty() and not _selected_contact.begins_with("salvo:") and _combat_controller.engine.units.has(_selected_contact)
	var label_txt: String = "DIRECT INTERCEPT"
	match target_course:
		InterceptCourse.BROADSIDE_CLOSURE:
			if has_tgt:
				_combat_controller.issue_intercept(_selected_contact, "BROADSIDE_CLOSURE")
			else:
				_combat_controller.issue_waypoint(tgt_pos - dir_v * 1.3 + perp_v * 1.55)
			_combat_controller.issue_aspect(CombatUnitRef.Aspect.PORT)
			label_txt = "OBLIQUE BROADSIDE INTERCEPT"
		InterceptCourse.FLANK_INTERCEPT:
			if has_tgt:
				_combat_controller.issue_intercept(_selected_contact, "FLANK_INTERCEPT")
			else:
				_combat_controller.issue_waypoint(tgt_pos)
			_combat_controller.issue_aspect(CombatUnitRef.Aspect.FORE)
			label_txt = "HIGH-G DIRECT INTERCEPT"
		InterceptCourse.HOLD_COURSE:
			if has_tgt:
				_combat_controller.issue_intercept(_selected_contact, "HOLD_COURSE")
			else:
				_combat_controller.issue_waypoint(flag_pos - dir_v * 1.6 + perp_v * 2.1)
			_combat_controller.issue_aspect(CombatUnitRef.Aspect.PORT)
			label_txt = "DEFENSIVE STAND-OFF"
		InterceptCourse.HYPER_OUT:
			var h_res: Dictionary = _combat_controller.issue_hyper_out()
			var h_eta_s: int = int(ceil(float(h_res.get("eta_seconds", 0.0))))
			label_txt = "HYPER-LIMIT ESCAPE BURN"
			tgt_name = "HYPER-LIMIT (ETA %02d:%02d)" % [h_eta_s / 60, h_eta_s % 60]
	_engine_active_course_label = "%s -> %s" % [label_txt, tgt_name]
	if _audio != null:
		_audio.play_click()
	_show_officer_callout("HELM", "COURSE LOCKED — %s TOWARD %s!" % [label_txt, tgt_name.to_upper()], COLOR_FRIENDLY)
	_set_status("ASTROGATOR PLOTTED %s -> %s" % [label_txt, tgt_name], COLOR_PREDICTION)
	_refresh_combat_engine_ui()


func _order_present_aspect(target_aspect: int) -> void:
	if not _session.is_battle_stations():
		_set_status("RAISE BATTLE STATIONS BEFORE ORDERING SIDEWALL ROLL", COLOR_ALERT)
		return
	_combat_controller.issue_aspect(target_aspect)
	_set_status("HELM ROLLING TO PRESENT SELECTED SIDEWALL ASPECT", COLOR_FRIENDLY)
	_refresh_combat_engine_ui()


func _execute_tactical_weapon(weapon_id: String) -> void:
	if weapon_id != "engine_scan" and not _session.is_battle_stations():
		_set_status("SOUND BATTLE STATIONS BEFORE FIRING WEAPONS", COLOR_ALERT)
		return
	match weapon_id:
		"engine_broadside":
			_fire_warspite_broadside()
		"engine_escort_strike":
			_fire_offensive_salvo()
		"engine_tf_strike":
			_fire_allied_tf_salvo()
		"engine_tot":
			_fire_tot_salvo()
		"engine_scan":
			_scan_selected_transponder()
	_refresh_combat_engine_ui()


func _fire_warspite_broadside() -> void:
	var res: Dictionary = _combat_controller.issue_strike(_selected_contact, "", false)
	_set_status("WARSPITE BROADSIDE LAUNCHED" if res.get("ok", false) else str(res.get("reason", "STRIKE UNAVAILABLE")), COLOR_FRIENDLY if res.get("ok", false) else COLOR_ALERT)


func _fire_offensive_salvo() -> void:
	var res: Dictionary = _combat_controller.issue_strike(_selected_contact, "escort", false)
	if res.get("ok", false):
		if _audio != null:
			_audio.play_voice("gallant_strike_ack")
		_show_officer_callout("ESCORT STRIKE", "LOCK CONFIRMED — BIRDS AWAY ON YOUR MARK!", COLOR_GHOST)
	else:
		_set_status(str(res.get("reason", "ESCORT STRIKE UNAVAILABLE")), COLOR_ALERT)


func _fire_tot_salvo() -> void:
	var res: Dictionary = _combat_controller.issue_tot_barrage(_selected_contact)
	if res.get("ok", false):
		if _audio != null:
			_audio.play_click()
			_audio.play_voice("tac_tot_staged", true)
		_set_status("FLEET ToT BARRAGE STAGED (%d NOW, %d STAGGERED · ETA %.0fs)" % [int(res.get("launched_now", 0)), int(res.get("queued", 0)), float(res.get("eta_s", 0.0))], COLOR_PREDICTION)
	else:
		_set_status(str(res.get("reason", "TOT UNAVAILABLE")), COLOR_ALERT)


func _fire_allied_tf_salvo() -> void:
	var tfs: Array[Dictionary] = _combat_controller.get_allied_task_forces()
	if tfs.is_empty():
		return
	var tf_id: String = str(tfs[0]["unit_id"])
	var res: Dictionary = _combat_controller.issue_tf_strike(tf_id, _selected_contact)
	if res.get("ok", false):
		if _audio != null:
			_audio.play_click()
			_audio.play_voice("m08_sovereign_ack", true)
		_show_officer_callout("RANS SOVEREIGN (TF 14.4)", "COPY WARSPITE — TF 14.4 STARLANCE SALVOS AWAY ON DESIGNATED TARGET!", Color(0.34, 0.74, 1.0))
		_set_status("TF 14.4 LAUNCHED %d STARLANCE SALVO(S)" % int(res.get("fired", 1)), Color(0.34, 0.74, 1.0))
	else:
		_set_status(str(res.get("reason", "TF 14.4 STRIKE UNAVAILABLE")), COLOR_ALERT)


func _set_focused_tf(tf_id: String) -> void:
	_focused_tf_id = tf_id
	if _holotank != null:
		_holotank.set_focused_tf(_focused_tf_id)
	if _focused_tf_id.is_empty():
		_set_status("NAV FOCUS: TF 14.2 (RANS WARSPITE) · Right-click Holotank to plot Warspite waypoint", COLOR_FRIENDLY)
	else:
		_set_status("NAV FOCUS: TF 14.4 (RANS SOVEREIGN) · Right-click Holotank to plot TF 14.4 waypoint (F1=Warspite)", Color(0.34, 0.74, 1.0))
	_refresh_combat_engine_ui()


func _toggle_focused_tf(tf_id: String) -> void:
	_set_focused_tf("" if _focused_tf_id == tf_id else tf_id)


func _set_allied_tf_directive(tf_leader_id: String, directive: String) -> void:
	var res: Dictionary = _combat_controller.issue_tf_directive(tf_leader_id, directive, _selected_contact)
	if res.get("ok", false):
		if _audio != null:
			_audio.play_click()
			_audio.play_voice("m08_sovereign_ack", false)
		_show_officer_callout("RANS SOVEREIGN (TF 14.4)", "ACKNOWLEDGED WARSPITE — EXECUTING %s!" % directive.replace("_", " "), Color(0.34, 0.74, 1.0))
		_set_status("TF 14.4 DIRECTIVE: %s" % directive.replace("_", " "), Color(0.34, 0.74, 1.0))
	else:
		_set_status(str(res.get("reason", "TF 14.4 DIRECTIVE FAILED")), COLOR_ALERT)
	_refresh_combat_engine_ui()


func _set_salvo_flight_profile(profile_id: int) -> void:
	if _combat_controller == null:
		return
	_combat_controller.set_flight_profile(profile_id)
	if _audio != null:
		_audio.play_click()
	var pname: String = "COLD COAST (STEALTH POP-UP)" if profile_id == 1 else "BALLISTIC SPRINT"
	_set_status("SALVO DOCTRINE SET: " + pname, COLOR_GHOST if profile_id == 1 else COLOR_FRIENDLY)
	_refresh_combat_engine_ui()


func _set_salvo_ew_mix(enabled: bool) -> void:
	if _combat_controller == null:
		return
	_combat_controller.set_ew_mix(enabled)
	if _audio != null:
		_audio.play_click()
	_set_status(
		"MIXED SALVO ENABLED: RANS-EW MIRAGE DECOYS ARMED (4× GHOST SIGNATURES)" if enabled else "MIXED SALVO DISABLED: STANDARD STRIKE ORDNANCE ONLY",
		Color(0.64, 0.52, 1.0) if enabled else COLOR_FRIENDLY
	)
	_refresh_combat_engine_ui()


func _order_roll_ship() -> void:
	if _combat_controller == null:
		return
	var res: Dictionary = _combat_controller.issue_roll_ship()
	if _audio != null:
		_audio.play_click()
	if res.get("ok", false):
		_set_status("HELM: ROLLING 180° TO PRESENT %s SIDEWALL (%.0fs)" % [str(res.get("target_aspect", "")), float(res.get("duration_s", 8.0))], COLOR_PREDICTION)
	else:
		_set_status(str(res.get("reason", "ROLL UNAVAILABLE")), COLOR_ALERT)
	_refresh_combat_engine_ui()


func _set_power_posture(posture_id: int) -> void:
	if _combat_controller == null:
		return
	var res: Dictionary = _combat_controller.issue_power_posture(posture_id)
	if _audio != null:
		_audio.play_click()
	if res.get("ok", false):
		_set_status("ENGINEERING: REACTOR POSTURE -> " + str(res.get("posture_name", "")), COLOR_PREDICTION if posture_id != 0 else COLOR_FRIENDLY)
	else:
		_set_status(str(res.get("reason", "POSTURE UNAVAILABLE")), COLOR_ALERT)
	_refresh_combat_engine_ui()


func _set_escort_stance(unit_id: String, stance_id: int) -> void:
	if _combat_controller == null:
		return
	var prev_stance: int = -1
	var callsign: String = unit_id.to_upper()
	if _combat_controller.engine != null:
		var u = _combat_controller.engine.get_unit(unit_id)
		if u != null:
			prev_stance = int(u.escort_stance)
			var clean_name: String = str(u.display_name).strip_edges()
			if not clean_name.is_empty():
				callsign = clean_name.replace("RANS ", "").to_upper()
	var res: Dictionary = _combat_controller.issue_escort_stance(unit_id, stance_id)
	if _audio != null:
		_audio.play_click()
	if res.get("ok", false):
		var stance_name: String = str(res.get("stance_name", ""))
		if stance_id == prev_stance:
			_set_status("FLAG COMMS: %s ALREADY IN %s STANCE" % [callsign, stance_name], COLOR_MUTED)
		else:
			var voice_id: String = "escort_screen_ack"
			var confirm_msg: String = "Aye, Flag — closing to Aegis screen, point defense interlocked."
			var accent: Color = COLOR_FRIENDLY
			match stance_id:
				1: # FORWARD_PICKET
					voice_id = "escort_picket_ack"
					confirm_msg = "Aye, Flag — moving to forward picket, active sensors online."
					accent = COLOR_GHOST
				2: # FLANK_HAMMER
					voice_id = "escort_flank_ack"
					confirm_msg = "Aye, Flag — executing flanking maneuver."
					accent = COLOR_PREDICTION
			if _audio != null:
				_audio.play_voice(voice_id, true)
			_show_officer_callout("%s · COMMS" % callsign, confirm_msg, accent)
			_set_status("FLAG COMMS: %s -> %s STANCE" % [callsign, stance_name], accent)
	else:
		_set_status(str(res.get("reason", "ESCORT ORDER FAILED")), COLOR_ALERT)
	_refresh_combat_engine_ui()


func _toggle_grav_drive() -> void:
	if _combat_controller == null:
		return
	var res: Dictionary = _combat_controller.issue_toggle_grav_drive()
	if not res.get("ok", false):
		_set_status(str(res.get("reason", "GRAV-DRIVE UNAVAILABLE")), COLOR_MUTED)
		return
	if _audio != null:
		_audio.play_click()
	if str(res.get("action", "")) == "GO_DARK":
		_show_officer_callout("ASTROGATOR", "ALL SHIPS DROPPING GRAVITY WEDGES — RUNNING DARK ON BALLISTIC DRIFT!", COLOR_GHOST)
		_set_status("GRAV-DRIVE OFFLINE · Running dark on ballistic inertia (stealth active)", COLOR_GHOST)
	else:
		var sp_s: int = int(round(float(res.get("spinup_s", 360.0))))
		var sp_txt: String = "%02d:%02d" % [sp_s / 60, sp_s % 60]
		_show_officer_callout("ASTROGATOR", "BRINGING GRAVITY WEDGES ONLINE — SIDEWALLS & THRUST IN %s!" % sp_txt, COLOR_PREDICTION)
		_set_status("GRAV-DRIVE SPINNING UP (%s) — Gravity wedge signature exposed!" % sp_txt, COLOR_PREDICTION)
	_refresh_combat_engine_ui()


func _deploy_ew_decoy() -> void:
	var res: Dictionary = _combat_controller.issue_ew_decoy()
	if res.get("ok", false):
		if _audio != null:
			_audio.play_voice("ew_decoy_deployed", true)
		_show_officer_callout("EW", "DECOY DRONE DEPLOYED — FALSE FLAGSHIP WEDGE BLOOMING (+25% PD)!", COLOR_GHOST)
		_set_status("EW DECOY DRONE DEPLOYED (+25% PD & EW DEFLECTION)", COLOR_GHOST)
	else:
		_set_status(str(res.get("reason", "NO DECOYS")), COLOR_ALERT)
	_refresh_combat_engine_ui()


func _toggle_cic_log() -> void:
	if not is_instance_valid(_cic_log_panel):
		return
	if _audio != null:
		_audio.play_click()
	_cic_log_panel.visible = not _cic_log_panel.visible
	if _cic_log_panel.visible:
		_cic_log_panel.move_to_front()
		_refresh_cic_log_drawer()


func _refresh_cic_log_drawer() -> void:
	if _session == null:
		return
	if is_instance_valid(_cic_log_button):
		_cic_log_button.text = "CIC LOG (%d)" % _session.cic_log.size()
	if not is_instance_valid(_cic_log_text):
		return
	var lines: PackedStringArray = PackedStringArray()
	for entry in _session.cic_log:
		lines.append("[T+%s] [%s] %s" % [entry["time_str"], entry["station"], entry["message"]])
	_cic_log_text.text = "\n".join(lines)


func _dispatch_marine_boarding() -> void:
	var res: Dictionary = _combat_controller.issue_marine_boarding()
	if not res.get("ok", false):
		_set_status(str(res.get("reason", "BOARDING UNAVAILABLE")), COLOR_MUTED)
		return
	_show_officer_callout("FLAG COMMS", "RANS TALON-1 LAUNCHED — BOARDING SURRENDERED VESSEL FOR INTEL!", COLOR_PREDICTION)
	_set_status("RANS TALON-1 DISPATCHED — BOARDING SURRENDERED VESSEL FOR INTEL", COLOR_PREDICTION)
	_refresh_combat_engine_ui()


func _scan_selected_transponder() -> void:
	var res: Dictionary = _combat_controller.issue_transponder_scan(_selected_contact)
	if res.get("ok", false):
		if _audio != null:
			_audio.play_click()
		var msg: String = "SPOOFED TRANSPONDER UNMASKED — HOSTILE Q-SHIP!" if bool(res.get("unmasked", false)) else "TRANSPONDER VERIFIED AUTHENTIC."
		_show_officer_callout("EW / SPECTRE", msg, COLOR_ALERT if bool(res.get("unmasked", false)) else COLOR_GHOST)
		_set_status(msg, COLOR_ALERT if bool(res.get("unmasked", false)) else COLOR_GHOST)
	else:
		_set_status(str(res.get("reason", "TRANSPONDER SCAN UNAVAILABLE")), COLOR_MUTED)
	_refresh_combat_engine_ui()


func _plot_custom_waypoint(target_lm: Vector2) -> void:
	if not _focused_tf_id.is_empty():
		var tf_res: Dictionary = _combat_controller.issue_tf_waypoint(_focused_tf_id, target_lm)
		if tf_res.get("ok", false):
			if _audio != null:
				_audio.play_click()
				_audio.play_voice("m08_sovereign_ack", false)
			_show_officer_callout("RANS SOVEREIGN (TF 14.4)", "NEW NAV WAYPOINT RECEIVED — ADJUSTING TF 14.4 VECTOR!", Color(0.34, 0.74, 1.0))
			_set_status("TF 14.4 PLOTTED WAYPOINT (%.1f lm from Warspite)" % target_lm.length(), Color(0.34, 0.74, 1.0))
			_refresh_combat_engine_ui()
		return
	var flag_id: String = _combat_controller.flagship_id
	var flag_pos: Vector2 = _combat_controller.engine.get_unit_position_lm(flag_id)
	var world_lm: Vector2 = flag_pos + target_lm
	if _combat_controller.issue_waypoint(world_lm):
		_engine_active_course_label = "CUSTOM NAV WAYPOINT (%.1f lm)" % target_lm.length()
		if _audio != null:
			_audio.play_click()
		_set_status("HELM PLOTTED CUSTOM WAYPOINT (%.1f lm bearing)" % target_lm.length(), COLOR_PREDICTION)
		_refresh_combat_engine_ui()


func _fire_counter_missile() -> void:
	if not _session.is_battle_stations():
		_set_status("SOUND BATTLE STATIONS TO MAN MISSILE DEFENSE", COLOR_ALERT)
		return
	var target_sid: String = _selected_contact
	if not target_sid.begins_with("salvo:"):
		# Prioritize the closest UNENGAGED inbound hostile salvo first, falling back to closest overall
		var pic: Dictionary = _combat_controller.get_bridge_tactical_picture()
		var best_unengaged_eta: float = INF
		var best_any_eta: float = INF
		var best_any_sid: String = ""
		for s in pic.get("salvos", []):
			if not bool(s.get("is_friendly", false)) and str(s.get("kind_name", "")) == "STRIKE":
				var eta_v: float = float(s.get("eta_seconds", INF))
				var cand_id: String = "salvo:" + str(s.get("salvo_id", ""))
				if not bool(s.get("cm_engaged", false)) and eta_v < best_unengaged_eta:
					best_unengaged_eta = eta_v
					target_sid = cand_id
				if eta_v < best_any_eta:
					best_any_eta = eta_v
					best_any_sid = cand_id
		if not target_sid.begins_with("salvo:") and not best_any_sid.is_empty():
			target_sid = best_any_sid
	var res: Dictionary = _combat_controller.issue_counter_missile(target_sid)
	_set_status("COUNTER-MISSILE INTERCEPT LAUNCHED" if res.get("ok", false) else str(res.get("reason", "CM UNAVAILABLE")), COLOR_PREDICTION if res.get("ok", false) else COLOR_ALERT)
	_refresh_combat_engine_ui()


func _toggle_holotank_map_mode() -> void:
	if _holotank == null:
		return
	if _audio != null:
		_audio.play_click()
	_holotank.set_system_map_mode(not _holotank.is_system_map_mode())


func _on_holotank_map_mode_changed(is_sys: bool) -> void:
	if not is_instance_valid(_map_mode_button):
		return
	_map_mode_button.text = "TACTICAL VIEW (TAB)" if is_sys else "SYSTEM MAP (TAB)"
	var accent: Color = COLOR_GHOST if is_sys else COLOR_PREDICTION
	_map_mode_button.add_theme_stylebox_override(
		"normal",
		_make_style(Color(0.045, 0.085, 0.13), accent, 6, 5)
	)


func _is_mission_concluded() -> bool:
	if _debrief_shown:
		return true
	if _combat_controller != null and _combat_controller.outcome != "IN_PROGRESS":
		return true
	return false


func _toggle_pause() -> void:
	if _is_mission_concluded():
		_paused = true
		if _pause_button != null:
			_pause_button.disabled = true
			_pause_button.text = "ENDED"
		_set_status("MISSION CONCLUDED — OPEN DEBRIEFING OR RETURN TO SECTOR MAP", COLOR_FRIENDLY)
		_show_debriefing()
		return
	_paused = not _paused
	_pause_button.text = "RESUME" if _paused else "PAUSE"
	_set_status("SIMULATION PAUSED" if _paused else "SIMULATION RESUMED", COLOR_PREDICTION)


func _set_status(message: String, color: Color) -> void:
	_order_status.text = message
	_order_status.add_theme_color_override("font_color", color)


func _format_duration(time_seconds: float) -> String:
	var total_seconds: int = int(floor(maxf(time_seconds, 0.0)))
	return "%02d:%02d" % [total_seconds / 60, total_seconds % 60]


func _select_station(station: String) -> void:
	if station == "TACTICAL" and not _session.is_battle_stations():
		_set_status("SOUND BATTLE STATIONS TO MAN TACTICAL STATION", COLOR_ALERT)
		return
	_selected_station = station
	_station_title_label.text = station + " STATION"
	match station:
		"TACTICAL":
			_station_subtitle_label.text = "Weapons, missile salvos, and point-defense coordination."
		"EW":
			_station_subtitle_label.text = "Passive/active sensors, emissions, and counter-EW."
		"ASTROGATOR":
			_station_subtitle_label.text = "Flagship orientation, sidewall presentation, and maneuvers."
		"FLAG COMMS":
			_station_subtitle_label.text = "Subordinate division orders and escort screen formation."
		"ENGINEERING":
			_station_subtitle_label.text = "Hull integrity, sidewall status, and damage reports."

	for name in _station_views:
		_station_views[name].visible = (name == station)
	if _holotank != null:
		_holotank.set_intercept_preview(station == "ASTROGATOR", "")
	_refresh_station_buttons()


func _refresh_station_buttons() -> void:
	var gq_on: bool = _session.is_battle_stations()
	if not gq_on and _selected_station == "TACTICAL":
		_selected_station = "ASTROGATOR"
		for v_name in _station_views:
			_station_views[v_name].visible = (v_name == _selected_station)
	var CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
	var eng = _combat_controller.engine if _combat_controller != null else null
	var flag = eng.get_unit(_combat_controller.flagship_id) if eng != null else null
	# Live engine conditions driving station badges
	var hostile_inbound: bool = false
	var friendly_strike_in_flight: bool = false
	if eng != null:
		for s_b in eng.salvos:
			if s_b.kind == 0 and s_b.is_active(): # STRIKE
				if s_b.is_friendly:
					friendly_strike_in_flight = true
				else:
					hostile_inbound = true
	var sensors_active: bool = flag != null and flag.sensor_mode == CombatUnitRef.SensorMode.ACTIVE
	var decoy_active: bool = false
	if eng != null:
		for uid_b in eng.units:
			var u_b = eng.units[uid_b]
			if u_b.is_alive() and u_b.get_iff_name() == "FRIENDLY" and u_b.ew_decoy_active_remaining > 0.0:
				decoy_active = true
				break
	var can_board: bool = _combat_controller != null and _combat_controller.can_dispatch_marines()
	var boarding_underway: bool = eng != null and not str(eng.active_boarding_target_id).is_empty()
	var badge_ctx: Dictionary = {
		"controller": _combat_controller,
		"flag": flag,
		"gq_on": gq_on,
		"hostile_inbound": hostile_inbound,
		"friendly_strike_in_flight": friendly_strike_in_flight,
		"sensors_active": sensors_active,
		"decoy_active": decoy_active,
		"can_board": can_board,
		"boarding_underway": boarding_underway
	}
	for station in _station_buttons:
		var button: Button = _station_buttons[station]
		if station == "TACTICAL":
			button.disabled = not gq_on
			button.tooltip_text = "Sound BATTLE STATIONS (top bar) to man Tactical Station." if not gq_on else "Weapons, missile salvos, and point-defense coordination."
		var badge: String = ""
		var badge_color: Color = COLOR_PANEL_EDGE
		var st_view = _station_views.get(station, null)
		if st_view != null and st_view.has_method("get_badge"):
			var b_info: Dictionary = st_view.get_badge(badge_ctx)
			badge = str(b_info.get("badge", ""))
			badge_color = b_info.get("color", COLOR_PANEL_EDGE)

		var pulse_on: bool = sin(_badge_pulse_time * 5.2) > -0.2
		var has_alert: bool = (badge == " !")
		var has_info: bool = (badge == " •")
		var display_badge: String = ("  ●!" if pulse_on else "  ○!") if has_alert else ("  ●" if has_info else "")
		button.text = station + display_badge
		var is_selected: bool = (station == _selected_station)
		var base_edge: Color = COLOR_PANEL_EDGE.lerp(COLOR_PANEL_EDGE_RED, _red_alert_blend)
		var border_color: Color = COLOR_FRIENDLY if is_selected else (badge_color if (has_alert or has_info) else base_edge)
		var idle_fill: Color = Color(0.045, 0.085, 0.13).lerp(Color(0.042, 0.028, 0.030), _red_alert_blend)
		var active_fill: Color = Color(0.10, 0.16, 0.21).lerp(Color(0.10, 0.050, 0.054), _red_alert_blend)
		var fill_color: Color = active_fill if is_selected else idle_fill
		button.add_theme_stylebox_override(
			"normal",
			_make_style(fill_color, border_color, 6, 7)
		)
