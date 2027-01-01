class_name TacticalStation
extends VBoxContainer

# TACTICAL bridge station: salvo flight profile, dynamic fire-control options,
# and counter-missile defense readiness.

const BridgeThemeRef = preload("res://scripts/ui/bridge_theme.gd")
const BridgeUIHelpersRef = preload("res://scripts/ui/bridge_ui_helpers.gd")
const CombatSalvoRef = preload("res://scripts/combat/combat_salvo.gd")

signal flight_profile_selected(profile: int)
signal ew_mix_toggled(enabled: bool)
signal weapon_requested(weapon_id: String)
signal counter_missile_requested()
signal counter_missile_hover_changed(hovered: bool)

var pd_label: Label
var salvo_profile_sprint_btn: Button
var salvo_profile_cold_btn: Button
var ew_mix_button: Button
var target_label: Label
var options_box: VBoxContainer
var option_widgets: Dictionary = {}
var counter_magazine_label: Label
var counter_missile_status: Label
var counter_missile_button: Button


func _init() -> void:
	BridgeUIHelpersRef.init_station_box(self)
	_build()


func _build() -> void:
	add_child(BridgeUIHelpersRef.make_label("ONGOING ACTIONS & READINESS", 10, BridgeThemeRef.COLOR_MUTED))
	pd_label = BridgeUIHelpersRef.make_label("", 11, BridgeThemeRef.COLOR_FRIENDLY)
	pd_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(pd_label)

	add_child(HSeparator.new())
	add_child(BridgeUIHelpersRef.make_label("SALVO FLIGHT PROFILE", 10, BridgeThemeRef.COLOR_MUTED))
	var prof_row: HBoxContainer = HBoxContainer.new()
	prof_row.add_theme_constant_override("separation", 6)
	salvo_profile_sprint_btn = BridgeUIHelpersRef.make_button("● SPRINT", BridgeThemeRef.COLOR_FRIENDLY)
	salvo_profile_sprint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	salvo_profile_sprint_btn.tooltip_text = "Full-burn ballistic sprint: fastest time-to-target."
	salvo_profile_sprint_btn.pressed.connect(func() -> void: flight_profile_selected.emit(0))
	prof_row.add_child(salvo_profile_sprint_btn)
	salvo_profile_cold_btn = BridgeUIHelpersRef.make_button("COLD COAST", BridgeThemeRef.COLOR_GHOST)
	salvo_profile_cold_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	salvo_profile_cold_btn.tooltip_text = "Stealth ballistic coast: stays dark until 1.25 lm terminal pop-up, halving enemy CM reaction window (+10% PD evasion)."
	salvo_profile_cold_btn.pressed.connect(func() -> void: flight_profile_selected.emit(1))
	prof_row.add_child(salvo_profile_cold_btn)
	add_child(prof_row)

	ew_mix_button = BridgeUIHelpersRef.make_button("MIX MIRAGE EW: OFF", Color(0.64, 0.52, 1.0))
	ew_mix_button.tooltip_text = "Mix RANS-EW Mirage ghost-replication decoys into strike broadsides (4× false signatures per bird, +35% enemy CM & PD confusion)."
	ew_mix_button.visible = false
	ew_mix_button.pressed.connect(func() -> void: ew_mix_toggled.emit(not ew_mix_button.text.contains("ON")))
	add_child(ew_mix_button)

	add_child(BridgeUIHelpersRef.make_label("TARGET FIRE CONTROL  (RULE-BASED)", 10, BridgeThemeRef.COLOR_MUTED))
	target_label = BridgeUIHelpersRef.make_label("Select a hostile contact on the left or Holotank.", 11, BridgeThemeRef.COLOR_PREDICTION)
	target_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(target_label)

	options_box = VBoxContainer.new()
	options_box.add_theme_constant_override("separation", 6)
	add_child(options_box)

	add_child(HSeparator.new())
	add_child(BridgeUIHelpersRef.make_label("MISSILE DEFENSE  (RANS SPITFIRE)", 10, BridgeThemeRef.COLOR_MUTED))
	counter_magazine_label = BridgeUIHelpersRef.make_label("", 10, BridgeThemeRef.COLOR_FRIENDLY)
	counter_magazine_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(counter_magazine_label)
	counter_missile_status = BridgeUIHelpersRef.make_label("", 11, BridgeThemeRef.COLOR_MUTED)
	counter_missile_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(counter_missile_status)
	counter_missile_button = BridgeUIHelpersRef.make_button("FIRE COUNTER-MISSILE", BridgeThemeRef.COLOR_ALERT)
	counter_missile_button.pressed.connect(func() -> void: counter_missile_requested.emit())
	counter_missile_button.mouse_entered.connect(func() -> void: counter_missile_hover_changed.emit(true))
	counter_missile_button.mouse_exited.connect(func() -> void: counter_missile_hover_changed.emit(false))
	add_child(counter_missile_button)


func refresh(ctx: Dictionary) -> void:
	var ctrl = ctx["controller"]
	var session = ctx["session"]
	var pic: Dictionary = ctx["pic"]
	var insp: Dictionary = ctx["insp"]
	var selected_contact: String = str(ctx["selected_contact"])
	var inbound_count: int = int(ctx["inbound_count"])
	var sim_now: float = float(ctx["sim_now"])
	var gq_active: bool = session.is_battle_stations()

	var opts: Array[Dictionary] = []
	if insp.get("valid", false) and insp.get("kind", "") == "UNIT":
		target_label.text = "TARGET: %s · %.1f lm (%s)" % [str(insp["display_name"]), float(insp["distance_lm"]), str(insp["iff_name"])]
		target_label.add_theme_color_override("font_color", BridgeThemeRef.COLOR_ENEMY if str(insp["iff_name"]) == "HOSTILE" else BridgeThemeRef.COLOR_PREDICTION)
		if bool(insp.get("can_scan", false)):
			opts.append({"id": "engine_scan", "title": "TRANSPONDER INTERROGATION", "btn": "SCAN TRANSPONDER (SPECTRE)", "enabled": true})
		if str(insp.get("iff_name", "")) == "HOSTILE":
			var fl = ctrl.engine.get_unit(ctrl.flagship_id)
			var fl_rem: int = fl.strike_salvos_remaining if fl != null else 0
			var fl_max: int = fl.strike_salvos_max if fl != null else 0
			var fl_tubes_act: int = fl.get_active_strike_tubes() if fl != null else 6
			var fl_cd: float = maxf(0.0, fl.strike_reload_ready_time - sim_now) if fl != null else 0.0
			var fl_unmasked: bool = bool(insp.get("broadside_unmasked", true))
			var fl_short: String = "DAUNTLESS" if (fl != null and str(fl.display_name).to_upper().contains("DAUNTLESS")) else "WARSPITE"
			var fl_ew_tag: String = " + MIRAGE EW" if (ctrl.selected_ew_mix and fl != null and fl.ew_decoy_salvos_remaining > 0) else ""
			var fl_txt: String = (
				"ALL TUBES OFFLINE — REPAIR IN ENGINEERING" if fl_tubes_act <= 0
				else ("UNMASK BROADSIDE (ROLL PORT/STBD)" if not fl_unmasked
				else ("BROADSIDE EMPTY (0/%d)" % fl_max if fl_rem <= 0
				else ("RELOADING BROADSIDE %02d:%02d · MAG %d/%d" % [int(fl_cd) / 60, int(fl_cd) % 60, fl_rem, fl_max] if fl_cd > 0.5
				else "FIRE %s BROADSIDE (×%d%s) · MAG %d/%d" % [fl_short, fl_tubes_act, fl_ew_tag, fl_rem, fl_max])))
			)
			var tot_ok: bool = bool(insp.get("can_strike", false)) or bool(insp.get("can_escort_strike", false)) or bool(insp.get("can_tf_strike", false))
			var has_allied_tf: bool = not str(insp.get("allied_tf_id", "")).is_empty()
			var tot_txt: String = (
				"ALL TUBES OFFLINE — REPAIR IN ENGINEERING" if (fl_tubes_act <= 0 and not bool(insp.get("can_escort_strike", false)) and not bool(insp.get("can_tf_strike", false)))
				else ("UNMASK BROADSIDE (ROLL PORT/STBD)" if (not fl_unmasked and not bool(insp.get("can_escort_strike", false)) and not bool(insp.get("can_tf_strike", false)))
				else (("FIRE JOINT FLEET ToT (TF 14.2 + TF 14.4)" if has_allied_tf else "FIRE FLEET ToT BARRAGE (SATURATE PD)") if tot_ok else "ToT BARRAGE RELOADING"))
			)
			var esc_rem: int = 0
			var esc_max: int = 0
			var esc_min_cd: float = INF
			for uid_e in ctrl.engine.units:
				if uid_e == ctrl.flagship_id:
					continue
				var eu = ctrl.engine.units[uid_e]
				if eu.is_alive() and eu.get_iff_name() == "FRIENDLY" and eu.strike_tubes > 0 and (eu.follow_leader_id == ctrl.flagship_id or eu.follow_leader_id.is_empty()) and eu.ai_behavior != 9:
					esc_rem += eu.strike_salvos_remaining
					esc_max += eu.strike_salvos_max
					if eu.strike_salvos_remaining > 0:
						esc_min_cd = minf(esc_min_cd, maxf(0.0, eu.strike_reload_ready_time - sim_now))
			var esc_txt: String = (
				"ESCORT MAGS EMPTY (0/%d)" % esc_max if esc_rem <= 0
				else ("ESCORTS RELOADING %02d:%02d · MAG %d/%d" % [int(esc_min_cd) / 60, int(esc_min_cd) % 60, esc_rem, esc_max] if (esc_min_cd < INF and esc_min_cd > 0.5)
				else "FIRE ESCORT STRIKE · MAG %d/%d" % [esc_rem, esc_max])
			)
			opts.append({"id": "engine_broadside", "title": "WARSPITE BROADSIDE", "btn": fl_txt if gq_active else "BATTLE STATIONS REQUIRED", "enabled": gq_active and bool(insp.get("can_strike", false))})
			opts.append({"id": "engine_escort_strike", "title": "ESCORT STRIKE", "btn": esc_txt if gq_active else "BATTLE STATIONS REQUIRED", "enabled": gq_active and bool(insp.get("can_escort_strike", false))})
			if has_allied_tf:
				var tf_ready: bool = bool(insp.get("can_tf_strike", false))
				opts.append({
					"id": "engine_tf_strike",
					"title": "TF 14.4 STRIKE",
					"btn": ("FIRE TF 14.4 STRIKE (STARLANCE 7.5 lm)" if tf_ready else "TF 14.4 OUT OF STARLANCE RANGE / RELOADING") if gq_active else "BATTLE STATIONS REQUIRED",
					"enabled": gq_active and tf_ready
				})
			opts.append({"id": "engine_tot", "title": "TIME-ON-TARGET SALVO", "btn": tot_txt if gq_active else "BATTLE STATIONS REQUIRED", "enabled": gq_active and tot_ok})
	elif insp.get("valid", false) and insp.get("kind", "") == "SALVO":
		target_label.text = "CM LOCK: %s (×%d) — Click FIRE COUNTER-MISSILE below." % [str(insp["salvo_id"]), int(insp["active_count"])]
		target_label.add_theme_color_override("font_color", BridgeThemeRef.COLOR_ALERT)
	else:
		target_label.text = "Select a contact or inbound salvo on the Holotank."
		target_label.add_theme_color_override("font_color", BridgeThemeRef.COLOR_MUTED)

	var need_rebuild: bool = opts.size() != option_widgets.size()
	if not need_rebuild:
		for o in opts:
			if not option_widgets.has(o["id"]):
				need_rebuild = true
				break
	if need_rebuild:
		for ch in options_box.get_children():
			ch.queue_free()
		option_widgets.clear()
		for o in opts:
			var btn_w: Button = BridgeUIHelpersRef.make_button(o["btn"], BridgeThemeRef.COLOR_FRIENDLY)
			btn_w.custom_minimum_size.y = 30.0
			var wid: String = str(o["id"])
			btn_w.pressed.connect(func() -> void: weapon_requested.emit(wid))
			options_box.add_child(btn_w)
			option_widgets[wid] = {"button": btn_w}
	for o in opts:
		if option_widgets.has(o["id"]):
			var b_ref: Button = option_widgets[o["id"]]["button"]
			b_ref.text = str(o["btn"])
			b_ref.disabled = not bool(o["enabled"])

	# Sync Salvo Profile & Mirage EW Mix toggle buttons
	var cur_prof: int = ctrl.selected_flight_profile
	salvo_profile_sprint_btn.text = "● SPRINT" if cur_prof == CombatSalvoRef.FlightProfile.SPRINT else "SPRINT"
	salvo_profile_cold_btn.text = "● COLD COAST" if cur_prof == CombatSalvoRef.FlightProfile.COLD_COAST else "COLD COAST"
	var ew_rem_total: int = 0
	var ew_max_total: int = 0
	for uid_ew in ctrl.engine.units:
		var uew = ctrl.engine.units[uid_ew]
		if uew.is_alive() and uew.get_iff_name() == "FRIENDLY" and uew.ew_decoy_salvos_max > 0:
			ew_rem_total += uew.ew_decoy_salvos_remaining
			ew_max_total += uew.ew_decoy_salvos_max
	ew_mix_button.visible = (ew_max_total > 0)
	if ew_max_total > 0:
		ew_mix_button.disabled = (ew_rem_total <= 0)
		if ew_rem_total <= 0:
			ew_mix_button.text = "MIRAGE EW DEPLETED (0/%d)" % ew_max_total
		else:
			ew_mix_button.text = ("● MIX MIRAGE EW: ON (%d/%d)" if ctrl.selected_ew_mix else "MIX MIRAGE EW: OFF (%d/%d)") % [ew_rem_total, ew_max_total]

	# Counter-missile readiness & minimum arming range check
	var cm_rem_total: int = 0
	var cm_max_total: int = 0
	var cm_min_cd: float = INF
	for uid_cm in ctrl.engine.units:
		var ucm = ctrl.engine.units[uid_cm]
		if ucm.is_alive() and ucm.get_iff_name() == "FRIENDLY" and ucm.cm_tubes > 0:
			cm_rem_total += ucm.cm_salvos_remaining
			cm_max_total += ucm.cm_salvos_max
			if ucm.cm_salvos_remaining > 0:
				cm_min_cd = minf(cm_min_cd, maxf(0.0, ucm.cm_reload_ready_time - sim_now))
	if cm_rem_total <= 0:
		counter_magazine_label.text = "CM TUBES: EMPTY · MAGAZINE: 0/%d SALVOS" % cm_max_total
		counter_magazine_label.add_theme_color_override("font_color", BridgeThemeRef.COLOR_ALERT)
	elif cm_min_cd < INF and cm_min_cd > 0.5:
		counter_magazine_label.text = "CM TUBES: RELOADING %02d:%02d · MAG: %d/%d" % [int(cm_min_cd) / 60, int(cm_min_cd) % 60, cm_rem_total, cm_max_total]
		counter_magazine_label.add_theme_color_override("font_color", BridgeThemeRef.COLOR_PREDICTION)
	else:
		counter_magazine_label.text = "CM TUBES: READY · TASK GROUP MAG: %d/%d SALVOS" % [cm_rem_total, cm_max_total]
		counter_magazine_label.add_theme_color_override("font_color", BridgeThemeRef.COLOR_FRIENDLY)

	var cm_too_close: bool = false
	var cm_min_dist: float = INF
	var selected_salvo_checked: bool = false
	if selected_contact.begins_with("salvo:"):
		var sel_s = ctrl.engine.get_salvo(selected_contact.substr(6))
		if sel_s != null and sel_s.is_active() and not sel_s.is_friendly:
			selected_salvo_checked = true
			cm_min_dist = ctrl.engine.salvo_distance_to_unit_lm(sel_s, ctrl.flagship_id)
			cm_too_close = (cm_min_dist < 0.45)
	if not selected_salvo_checked and inbound_count > 0:
		var any_in_envelope: bool = false
		for s_chk in pic.get("salvos", []):
			if not bool(s_chk.get("is_friendly", false)) and str(s_chk.get("kind_name", "")) == "STRIKE":
				var d_s: float = Vector2(s_chk.get("position_lm", Vector2.ZERO)).length()
				cm_min_dist = minf(cm_min_dist, d_s)
				if d_s >= 0.45:
					any_in_envelope = true
		cm_too_close = not any_in_envelope

	counter_missile_button.disabled = (not gq_active or inbound_count <= 0 or cm_too_close or cm_rem_total <= 0 or (cm_min_cd < INF and cm_min_cd > 0.5))
	counter_missile_button.text = (
		"BATTLE STATIONS REQUIRED"
		if not gq_active
		else (
			"TOO CLOSE FOR CM (< 0.45 lm)"
			if (inbound_count > 0 and cm_too_close)
			else "FIRE COUNTER-MISSILE"
		)
	)
	if not gq_active:
		counter_missile_status.text = "SOUND BATTLE STATIONS TO MAN MISSILE DEFENSE"
		counter_missile_status.add_theme_color_override("font_color", BridgeThemeRef.COLOR_ALERT)
	elif inbound_count > 0 and cm_too_close:
		counter_missile_status.text = "TOO CLOSE FOR CM (%.2f lm < 0.45 lm) — TERMINAL PD ONLY!" % cm_min_dist
		counter_missile_status.add_theme_color_override("font_color", BridgeThemeRef.COLOR_ALERT)
	elif inbound_count > 0:
		counter_missile_status.text = "%d INBOUND WARHEADS TRACKED — CM INTERCEPT READY" % inbound_count
		counter_missile_status.add_theme_color_override("font_color", BridgeThemeRef.COLOR_ALERT)
	else:
		counter_missile_status.text = "NO INBOUND HOSTILE SALVOS TRACKED"
		counter_missile_status.add_theme_color_override("font_color", BridgeThemeRef.COLOR_MUTED)


func get_badge(badge_ctx: Dictionary) -> Dictionary:
	if bool(badge_ctx.get("hostile_inbound", false)):
		return {"badge": " !", "color": BridgeThemeRef.COLOR_ALERT}
	if bool(badge_ctx.get("friendly_strike_in_flight", false)):
		return {"badge": " •", "color": BridgeThemeRef.COLOR_GHOST}
	return {"badge": "", "color": BridgeThemeRef.COLOR_PANEL_EDGE}
