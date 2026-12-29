class_name AstrogatorStation
extends VBoxContainer

# ASTROGATOR bridge station: sidewall aspect/roll maneuvers, intercept course
# plots, grav-drive EMCON stealth, planetary orbit insertion, and Hyper Out.

const BridgeThemeRef = preload("res://scripts/ui/bridge_theme.gd")
const BridgeUIHelpersRef = preload("res://scripts/ui/bridge_ui_helpers.gd")
const CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")

signal aspect_requested(target_aspect: int)
signal roll_ship_requested()
signal intercept_course_requested(course: int)
signal intercept_preview_changed(active: bool, course_id: String)
signal grav_drive_toggled()

# Course enum values mirror BridgeUI.InterceptCourse
const COURSE_FLANK_INTERCEPT: int = 1
const COURSE_BROADSIDE_CLOSURE: int = 2
const COURSE_HOLD_COURSE: int = 3
const COURSE_HYPER_OUT: int = 4
const COURSE_ORBIT_CALEDON: int = 5

var defense_aspect_label: Label
var astrogator_order_label: Label
var port_sidewall_button: Button
var starboard_sidewall_button: Button
var roll_ship_button: Button
var intercept_status_label: Label
var intercept_buttons: Dictionary = {}
var grav_drive_button: Button
var grav_drive_status: Label
var caledon_orbit_button: Button
var hyper_out_button: Button


func _init() -> void:
	BridgeUIHelpersRef.init_station_box(self)
	_build()


func _build() -> void:
	add_child(BridgeUIHelpersRef.make_label("SHIP ATTITUDE & ASPECT", 10, BridgeThemeRef.COLOR_MUTED))
	defense_aspect_label = BridgeUIHelpersRef.make_label("", 11, BridgeThemeRef.COLOR_ALERT)
	defense_aspect_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(defense_aspect_label)
	astrogator_order_label = BridgeUIHelpersRef.make_label("", 10, BridgeThemeRef.COLOR_MUTED)
	astrogator_order_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(astrogator_order_label)

	add_child(HSeparator.new())
	add_child(BridgeUIHelpersRef.make_label("ROLL / ORIENTATION ORDERS", 10, BridgeThemeRef.COLOR_MUTED))
	port_sidewall_button = BridgeUIHelpersRef.make_button("PRESENT PORT SIDEWALL", BridgeThemeRef.COLOR_FRIENDLY)
	port_sidewall_button.pressed.connect(func() -> void: aspect_requested.emit(CombatUnitRef.Aspect.PORT))
	add_child(port_sidewall_button)
	starboard_sidewall_button = BridgeUIHelpersRef.make_button("PRESENT STARBOARD SIDEWALL", BridgeThemeRef.COLOR_FRIENDLY)
	starboard_sidewall_button.pressed.connect(func() -> void: aspect_requested.emit(CombatUnitRef.Aspect.STARBOARD))
	add_child(starboard_sidewall_button)
	roll_ship_button = BridgeUIHelpersRef.make_button("ROLL SHIP 180° (FRESH SIDEWALL)", BridgeThemeRef.COLOR_PREDICTION)
	roll_ship_button.tooltip_text = "8-second 180° roll to swing your fresh opposite sidewall toward incoming fire. Broadside launchers pause during the roll."
	roll_ship_button.pressed.connect(func() -> void: roll_ship_requested.emit())
	add_child(roll_ship_button)

	add_child(HSeparator.new())
	add_child(BridgeUIHelpersRef.make_label("ASTROGATOR INTERCEPT PLOTS", 10, BridgeThemeRef.COLOR_MUTED))
	var plot_hint: Label = BridgeUIHelpersRef.make_label(
		"Hover enemy contacts on the Holotank to see their light-delayed probable courses & matching intercept plots. Click a plot to commit.",
		10,
		BridgeThemeRef.COLOR_GHOST
	)
	plot_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(plot_hint)
	intercept_status_label = BridgeUIHelpersRef.make_label("", 10, BridgeThemeRef.COLOR_MUTED)
	intercept_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(intercept_status_label)

	var intercept_specs: Array[Dictionary] = [
		{
			"course": COURSE_BROADSIDE_CLOSURE,
			"id": "BROADSIDE_CLOSURE",
			"text": "OPT 1: OBLIQUE BROADSIDE INTERCEPT (REC)",
			"color": BridgeThemeRef.COLOR_GHOST,
			"tip": "Curved approach keeping Sidewall angled to cruisers & broadsides unmasked; +10% lateral PD evasion."
		},
		{
			"course": COURSE_FLANK_INTERCEPT,
			"id": "FLANK_INTERCEPT",
			"text": "OPT 2: HIGH-G DIRECT INTERCEPT",
			"color": BridgeThemeRef.COLOR_ALERT,
			"tip": "Fastest closure into energy range; exposes FORE throat during initial sprint."
		},
		{
			"course": COURSE_HOLD_COURSE,
			"id": "HOLD_COURSE",
			"text": "OPT 3: DEFENSIVE STAND-OFF",
			"color": BridgeThemeRef.COLOR_FRIENDLY,
			"tip": "Holds lateral stand-off to bleed enemy missile fuel endurance & maximize CM window."
		}
	]
	for spec in intercept_specs:
		var cid_int: int = int(spec["course"])
		var cid_str: String = str(spec["id"])
		var btn: Button = BridgeUIHelpersRef.make_button(spec["text"], spec["color"])
		btn.tooltip_text = spec["tip"]
		btn.pressed.connect(func() -> void: intercept_course_requested.emit(cid_int))
		btn.mouse_entered.connect(func() -> void: intercept_preview_changed.emit(true, cid_str))
		btn.mouse_exited.connect(func() -> void: intercept_preview_changed.emit(false, ""))
		add_child(btn)
		intercept_buttons[cid_int] = btn

	add_child(HSeparator.new())
	add_child(BridgeUIHelpersRef.make_label("GRAV-DRIVE STEALTH (EMCON)", 10, BridgeThemeRef.COLOR_MUTED))
	grav_drive_button = BridgeUIHelpersRef.make_button("GO DARK (DROP GRAV-DRIVE / BALLISTIC)", BridgeThemeRef.COLOR_GHOST)
	grav_drive_button.tooltip_text = "Shut down gravity wedges to drift silently on ballistic inertia (invisible outside 0.45 lm; sidewalls & thrust offline). Powering back up takes 6 minutes (360s)."
	grav_drive_button.pressed.connect(func() -> void: grav_drive_toggled.emit())
	add_child(grav_drive_button)
	grav_drive_status = BridgeUIHelpersRef.make_label("", 10, BridgeThemeRef.COLOR_MUTED)
	grav_drive_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(grav_drive_status)

	add_child(HSeparator.new())
	add_child(BridgeUIHelpersRef.make_label("MISSION ORBIT & ESCAPE", 10, BridgeThemeRef.COLOR_MUTED))
	caledon_orbit_button = BridgeUIHelpersRef.make_button("PLOT ORBIT: CALEDON PRIME", BridgeThemeRef.COLOR_FRIENDLY)
	caledon_orbit_button.tooltip_text = "Available once enemy cruisers are neutralized and space is clear. Auto-warps to Caledon Prime orbit to complete the diplomatic mission."
	caledon_orbit_button.pressed.connect(func() -> void: intercept_course_requested.emit(COURSE_ORBIT_CALEDON))
	add_child(caledon_orbit_button)

	hyper_out_button = BridgeUIHelpersRef.make_button("HYPER OUT  (ESCAPE TO BORDER)", BridgeThemeRef.COLOR_PREDICTION)
	hyper_out_button.tooltip_text = "Plot escape course to the system Hyper-Limit. Auto-warps if enemy cannot intercept; exposes AFT throat."
	hyper_out_button.pressed.connect(func() -> void: intercept_course_requested.emit(COURSE_HYPER_OUT))
	hyper_out_button.mouse_entered.connect(func() -> void: intercept_preview_changed.emit(true, "HYPER_OUT"))
	hyper_out_button.mouse_exited.connect(func() -> void: intercept_preview_changed.emit(false, ""))
	add_child(hyper_out_button)


func refresh(ctx: Dictionary) -> void:
	var ctrl = ctx["controller"]
	var session = ctx["session"]
	var pic: Dictionary = ctx["pic"]
	var insp: Dictionary = ctx["insp"]
	var flag = ctx["flag"]
	var selected_contact: String = str(ctx["selected_contact"])
	var has_unit_target: bool = bool(ctx["has_unit_target"])
	var active_course_label: String = str(ctx["active_course_label"])
	var sim_now: float = float(ctx["sim_now"])
	var gq_active: bool = session.is_battle_stations()

	if flag != null:
		var asp_names: Array[String] = ["FORE (UNSHIELDED THROAT)", "PORT SIDEWALL", "STARBOARD SIDEWALL", "AFT (UNSHIELDED THROAT)"]
		var asp_cur: int = clampi(flag.presented_aspect, 0, 3)
		defense_aspect_label.text = "PRESENTED ASPECT: " + asp_names[asp_cur]
		defense_aspect_label.add_theme_color_override("font_color", BridgeThemeRef.COLOR_FRIENDLY if (asp_cur == 1 or asp_cur == 2) else BridgeThemeRef.COLOR_ALERT)
		if not gq_active:
			astrogator_order_label.text = "Raise BATTLE STATIONS (top bar) to enable sidewall roll maneuvers."
			astrogator_order_label.add_theme_color_override("font_color", BridgeThemeRef.COLOR_ALERT)
		else:
			astrogator_order_label.text = "Sidewall roll ready — select PORT or STARBOARD to angle shields."
			astrogator_order_label.add_theme_color_override("font_color", BridgeThemeRef.COLOR_MUTED)
		port_sidewall_button.disabled = (not gq_active) or (asp_cur == 1)
		port_sidewall_button.tooltip_text = "Sound BATTLE STATIONS to roll sidewalls." if not gq_active else "Roll ship to present Port sidewall."
		starboard_sidewall_button.disabled = (not gq_active) or (asp_cur == 2)
		starboard_sidewall_button.tooltip_text = "Sound BATTLE STATIONS to roll sidewalls." if not gq_active else "Roll ship to present Starboard sidewall."

		var port_p: float = (flag.port_sidewall_hp / maxf(1.0, flag.max_sidewall_hp)) * 100.0
		var stbd_p: float = (flag.starboard_sidewall_hp / maxf(1.0, flag.max_sidewall_hp)) * 100.0
		if flag.is_rolling():
			roll_ship_button.disabled = true
			roll_ship_button.text = "ROLLING 180° (%.1fs)..." % flag.roll_remaining_s
		else:
			roll_ship_button.disabled = false
			var next_side: String = "STARBOARD (%.0f%%)" % stbd_p if flag.presented_aspect == 1 else "PORT (%.0f%%)" % port_p
			roll_ship_button.text = "ROLL SHIP 180° -> %s" % next_side

		var ds_name: String = flag.get_drive_state_name()
		if ds_name == "OFFLINE":
			grav_drive_button.disabled = false
			grav_drive_button.text = "POWER UP GRAV-DRIVE (WEDGE ONLINE)"
			grav_drive_status.text = "GRAV-DRIVE: DARK (BALLISTIC DRIFT) · Stealth active, sidewalls & thrust offline."
			grav_drive_status.add_theme_color_override("font_color", BridgeThemeRef.COLOR_GHOST)
		elif ds_name == "SPINNING_UP":
			var rem_w: float = maxf(0.0, flag.wedge_ready_time - sim_now)
			grav_drive_button.disabled = true
			grav_drive_button.text = "WEDGE SPINNING UP (%02d:%02d)..." % [int(rem_w) / 60, int(rem_w) % 60]
			grav_drive_status.text = "Bringing gravity wedges online — signature exposed, sidewalls offline until ready."
			grav_drive_status.add_theme_color_override("font_color", BridgeThemeRef.COLOR_PREDICTION)
		else:
			grav_drive_button.disabled = false
			grav_drive_button.text = "GO DARK (DROP GRAV-DRIVE / BALLISTIC)"
			grav_drive_status.text = "GRAV-DRIVE: ONLINE · Full thrust & sidewalls active (detectable on passive gravitic sensors)."
			grav_drive_status.add_theme_color_override("font_color", BridgeThemeRef.COLOR_FRIENDLY)

	for course_key in intercept_buttons:
		var ibtn: Button = intercept_buttons[course_key]
		ibtn.disabled = not has_unit_target

	var hyper_active_e: bool = bool(pic.get("hyper_out_active", false))
	var hyper_eta_e: int = int(ceil(float(pic.get("hyper_eta_seconds", 0.0))))
	var hyper_dist_e: float = float(pic.get("hyper_distance_lm", 0.0))
	hyper_out_button.disabled = false
	hyper_out_button.text = (
		"HYPER OUT ACTIVE  ·  ETA %02d:%02d" % [hyper_eta_e / 60, hyper_eta_e % 60]
		if hyper_active_e
		else "EMERGENCY HYPER OUT (CROSS HYPER-LIMIT)"
	)
	if hyper_active_e:
		intercept_status_label.text = "HYPER-LIMIT ESCAPE BURN  ·  ETA %02d:%02d  (%.2f lm to boundary)" % [hyper_eta_e / 60, hyper_eta_e % 60, hyper_dist_e]
		intercept_status_label.add_theme_color_override("font_color", BridgeThemeRef.COLOR_PREDICTION)
	elif has_unit_target:
		var course_note: String = (" · Active: " + active_course_label) if not active_course_label.is_empty() else ""
		intercept_status_label.text = "INTERCEPT TARGET: %s (%.1f lm)%s" % [str(insp["display_name"]), float(insp["distance_lm"]), course_note]
		intercept_status_label.add_theme_color_override("font_color", BridgeThemeRef.COLOR_FRIENDLY if not active_course_label.is_empty() else BridgeThemeRef.COLOR_PREDICTION)
	elif not active_course_label.is_empty():
		intercept_status_label.text = "ACTIVE COURSE: " + active_course_label
		intercept_status_label.add_theme_color_override("font_color", BridgeThemeRef.COLOR_FRIENDLY)
	else:
		intercept_status_label.text = "Select any ship or convoy contact to plot Astrogator intercept courses."
		intercept_status_label.add_theme_color_override("font_color", BridgeThemeRef.COLOR_MUTED)

	# Planetary orbit insertion button
	var orb_bid: String = ""
	var orb_name: String = ""
	if selected_contact.begins_with("body:"):
		orb_bid = selected_contact.substr(5)
		var bi: Dictionary = ctrl.get_body_world_pos_lm(orb_bid)
		if bi.get("found", false):
			orb_name = str(bi["name"])
	elif ctrl.scenario != null and ctrl.scenario.victory_rules.has("orbit_body_id"):
		orb_bid = str(ctrl.scenario.victory_rules.get("orbit_body_id", ""))
		orb_name = str(ctrl.scenario.victory_rules.get("orbit_body_name", "CALEDON PRIME"))
	var orb_check: Dictionary = ctrl.can_plot_mission_orbit(orb_bid)
	caledon_orbit_button.disabled = orb_bid.is_empty() or not bool(orb_check.get("ok", false))
	var short_orb: String = orb_name.split("(")[0].strip_edges().to_upper()
	caledon_orbit_button.clip_text = true
	caledon_orbit_button.text = ("PLOT ORBIT: %s" % short_orb) if not short_orb.is_empty() else "PLOT ORBIT (SELECT PLANET)"
	if not bool(orb_check.get("ok", true)) and not orb_bid.is_empty():
		caledon_orbit_button.tooltip_text = str(orb_check.get("reason", "Defeat all hostile contacts first."))
	else:
		caledon_orbit_button.tooltip_text = "Plot orbital approach to %s." % (orb_name if not orb_name.is_empty() else "selected planet")


func get_badge(badge_ctx: Dictionary) -> Dictionary:
	var flag = badge_ctx.get("flag", null)
	if flag != null and flag.is_rolling():
		return {"badge": " •", "color": BridgeThemeRef.COLOR_PREDICTION}
	if (
		bool(badge_ctx.get("gq_on", false))
		and flag != null
		and bool(badge_ctx.get("hostile_inbound", false))
		and not (flag.presented_aspect == CombatUnitRef.Aspect.PORT or flag.presented_aspect == CombatUnitRef.Aspect.STARBOARD)
	):
		return {"badge": " !", "color": BridgeThemeRef.COLOR_ALERT}
	return {"badge": "", "color": BridgeThemeRef.COLOR_PANEL_EDGE}
