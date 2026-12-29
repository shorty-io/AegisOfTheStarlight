class_name EWStation
extends VBoxContainer

# EW bridge station: active/passive sensors, Ghost Decoy Drones, and
# RANS Spectre directional transponder interrogation.

const BridgeThemeRef = preload("res://scripts/ui/bridge_theme.gd")
const BridgeUIHelpersRef = preload("res://scripts/ui/bridge_ui_helpers.gd")
const CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")

signal sensor_mode_toggled()
signal decoy_deploy_requested()
signal transponder_scan_requested()

var status_label: Label
var breakdown_label: Label
var sensor_mode_button: Button
var decoy_button: Button
var decoy_status: Label
var scan_button: Button
var scan_status: Label


func _init() -> void:
	BridgeUIHelpersRef.init_station_box(self)
	_build()


func _build() -> void:
	add_child(BridgeUIHelpersRef.make_label("SENSOR & EMISSION STATUS", 10, BridgeThemeRef.COLOR_MUTED))
	status_label = BridgeUIHelpersRef.make_label("", 11, BridgeThemeRef.COLOR_GHOST)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(status_label)
	breakdown_label = BridgeUIHelpersRef.make_label("", 11, BridgeThemeRef.COLOR_TEXT)
	breakdown_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(breakdown_label)
	var ew_note: Label = BridgeUIHelpersRef.make_label(
		"Active radar boosts track quality and hit chance, but exposes task group emissions to enemy counter-EW after light delay.",
		10,
		BridgeThemeRef.COLOR_MUTED
	)
	ew_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(ew_note)

	add_child(HSeparator.new())
	add_child(BridgeUIHelpersRef.make_label("EW ORDERS", 10, BridgeThemeRef.COLOR_MUTED))
	sensor_mode_button = BridgeUIHelpersRef.make_button("ENABLE ACTIVE SENSORS", BridgeThemeRef.COLOR_GHOST)
	sensor_mode_button.pressed.connect(func() -> void: sensor_mode_toggled.emit())
	add_child(sensor_mode_button)

	add_child(HSeparator.new())
	add_child(BridgeUIHelpersRef.make_label("GHOST / DECOY DRONES", 10, BridgeThemeRef.COLOR_MUTED))
	decoy_button = BridgeUIHelpersRef.make_button("DEPLOY DECOY DRONE (2/2)", BridgeThemeRef.COLOR_GHOST)
	decoy_button.tooltip_text = "Launches a false-flagship gravity decoy for 45s (+25% effective PD/evasion against incoming missiles)."
	decoy_button.pressed.connect(func() -> void: decoy_deploy_requested.emit())
	add_child(decoy_button)
	decoy_status = BridgeUIHelpersRef.make_label("2/2 decoy drones ready in launch racks.", 10, BridgeThemeRef.COLOR_MUTED)
	decoy_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(decoy_status)

	add_child(HSeparator.new())
	scan_button = BridgeUIHelpersRef.make_button("SPECTRE: SCAN TRANSPONDER", BridgeThemeRef.COLOR_PREDICTION)
	scan_button.tooltip_text = "RANS Spectre directional transponder scan (<=4.0 lm) to verify civilian convoys and unmask cloned IDs."
	scan_button.pressed.connect(func() -> void: transponder_scan_requested.emit())
	add_child(scan_button)
	scan_status = BridgeUIHelpersRef.make_label("", 10, BridgeThemeRef.COLOR_MUTED)
	scan_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(scan_status)


func refresh(ctx: Dictionary) -> void:
	var ctrl = ctx["controller"]
	var pic: Dictionary = ctx["pic"]
	var insp: Dictionary = ctx["insp"]
	var flag = ctx["flag"]
	var has_unit_target: bool = bool(ctx["has_unit_target"])

	if flag != null:
		var is_act: bool = flag.sensor_mode == CombatUnitRef.SensorMode.ACTIVE
		sensor_mode_button.disabled = false
		sensor_mode_button.text = "RETURN TO PASSIVE SENSORS" if is_act else "ENABLE ACTIVE SENSORS"
		status_label.text = "EW: %s" % ("ACTIVE (EXPOSED)" if is_act else "PASSIVE (EMCON)")
		status_label.add_theme_color_override("font_color", BridgeThemeRef.COLOR_PREDICTION if is_act else BridgeThemeRef.COLOR_GHOST)

	var decoy_charges: int = 0
	var decoy_active_s: float = 0.0
	for uid_d in ctrl.engine.units:
		var ud = ctrl.engine.units[uid_d]
		if ud.is_alive() and ud.get_iff_name() == "FRIENDLY":
			decoy_charges += ud.ew_decoy_charges
			decoy_active_s = maxf(decoy_active_s, ud.ew_decoy_active_remaining)
	if decoy_active_s > 0.0:
		decoy_button.disabled = true
		decoy_button.text = "DECOY ACTIVE (%ds) · +25%% PD" % int(ceil(decoy_active_s))
		decoy_status.text = "False flagship wedge blooming (+25% PD & EW deflection). %d charges left." % decoy_charges
		decoy_status.add_theme_color_override("font_color", BridgeThemeRef.COLOR_GHOST)
	else:
		decoy_button.disabled = (decoy_charges <= 0)
		decoy_button.text = "DEPLOY DECOY DRONE (%d LEFT)" % decoy_charges
		decoy_status.text = "Ready — launches Ghost Decoy Drone (+25% PD & EW deflection)." if decoy_charges > 0 else "Decoy drone racks depleted."
		decoy_status.add_theme_color_override("font_color", BridgeThemeRef.COLOR_GHOST if decoy_charges > 0 else BridgeThemeRef.COLOR_MUTED)

	var is_m02b: bool = str(pic.get("mission_id", "")) == "M02B"
	var can_scan_sel: bool = bool(insp.get("can_scan", false))
	scan_button.visible = is_m02b or can_scan_sel
	scan_status.visible = scan_button.visible
	if scan_button.visible:
		scan_button.disabled = not can_scan_sel
		if has_unit_target:
			var d_name: String = str(insp.get("display_name", "CONTACT")).substr(0, 18)
			var iff_sel: String = str(insp.get("iff_name", ""))
			var is_scanned_sel: bool = bool(insp.get("transponder_scanned", false))
			var scanner_alive: bool = bool(insp.get("scanner_alive", false))
			var scan_dist: float = float(insp.get("scanner_distance_lm", insp.get("distance_lm", 0.0)))
			var scan_range: float = float(insp.get("scanner_range_lm", 4.0))
			if can_scan_sel:
				scan_button.text = "SPECTRE: SCAN %s" % d_name
				scan_status.text = "RANS Spectre directional scanner in range (%.1f / %.1f lm) — click to interrogate transponder." % [scan_dist, scan_range]
				scan_status.add_theme_color_override("font_color", BridgeThemeRef.COLOR_PREDICTION)
			elif is_scanned_sel and (iff_sel == "CIVILIAN" or iff_sel == "NEUTRAL"):
				scan_button.text = "VERIFIED: %s" % d_name
				scan_status.text = "Transponder already verified authentic — select an UNVERIFIED convoy to scan."
				scan_status.add_theme_color_override("font_color", BridgeThemeRef.COLOR_GHOST)
			elif iff_sel == "HOSTILE":
				scan_button.text = "HOSTILE — WEAPONS FREE"
				scan_status.text = "Target confirmed hostile — engage in TACTICAL or select another unverified convoy."
				scan_status.add_theme_color_override("font_color", BridgeThemeRef.COLOR_ALERT)
			elif not scanner_alive:
				scan_button.text = "SPECTRE SCANNER OFFLINE"
				scan_status.text = "RANS Spectre (FF-19) is unavailable — directional transponder scanner offline."
				scan_status.add_theme_color_override("font_color", BridgeThemeRef.COLOR_ALERT)
			else:
				scan_button.text = "SPECTRE SCAN (%.1f / %.1f LM)" % [scan_dist, scan_range]
				scan_status.text = "Close RANS Spectre within %.1f lm of %s (currently %.1f lm) to scan its transponder." % [scan_range, d_name, scan_dist]
				scan_status.add_theme_color_override("font_color", BridgeThemeRef.COLOR_MUTED)
		else:
			scan_button.text = "SPECTRE: SELECT CONVOY TO SCAN"
			scan_status.text = "Select an unverified convoy (Alpha, Beta, or Gamma) and close within 4.0 lm to scan."
			scan_status.add_theme_color_override("font_color", BridgeThemeRef.COLOR_MUTED)


func get_badge(badge_ctx: Dictionary) -> Dictionary:
	if bool(badge_ctx.get("sensors_active", false)) or bool(badge_ctx.get("decoy_active", false)):
		return {"badge": " •", "color": BridgeThemeRef.COLOR_PREDICTION}
	return {"badge": "", "color": BridgeThemeRef.COLOR_PANEL_EDGE}
