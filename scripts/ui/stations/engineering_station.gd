class_name EngineeringStation
extends VBoxContainer

# ENGINEERING bridge station: task-group hull/sidewall integrity, reactor heat,
# power postures, sidewall boost, damage control, missile-tube repair, overdrive,
# and subsystem readouts.

const BridgeThemeRef = preload("res://scripts/ui/bridge_theme.gd")
const BridgeUIHelpersRef = preload("res://scripts/ui/bridge_ui_helpers.gd")

signal power_posture_selected(posture_id: int)
signal sidewall_boost_requested()
signal damage_control_toggled()
signal tube_repair_toggled()
signal reactor_overdrive_toggled()

var defense_status_label: Label
var engineering_outcome_label: Label
var eng_heat_label: Label
var eng_heat_bar: ProgressBar
var power_posture_buttons: Dictionary = {}
var eng_sw_boost_btn: Button
var eng_sw_boost_status: Label
var eng_dc_btn: Button
var eng_dc_status: Label
var eng_tube_repair_btn: Button
var eng_tube_repair_status: Label
var eng_overdrive_btn: Button
var eng_overdrive_status: Label
var subsys_labels: Dictionary = {}


func _init() -> void:
	BridgeUIHelpersRef.init_station_box(self)
	_build()


func _build() -> void:
	add_child(BridgeUIHelpersRef.make_label("RANS WARSPITE INTEGRITY", 10, BridgeThemeRef.COLOR_MUTED))
	defense_status_label = BridgeUIHelpersRef.make_label("", 11, BridgeThemeRef.COLOR_FRIENDLY)
	defense_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(defense_status_label)
	engineering_outcome_label = BridgeUIHelpersRef.make_label("", 10, BridgeThemeRef.COLOR_MUTED)
	engineering_outcome_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(engineering_outcome_label)

	add_child(HSeparator.new())
	var heat_hdr: HBoxContainer = HBoxContainer.new()
	var heat_title: Label = BridgeUIHelpersRef.make_label("REACTOR THERMAL LOAD", 10, BridgeThemeRef.COLOR_MUTED)
	heat_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heat_hdr.add_child(heat_title)
	eng_heat_label = BridgeUIHelpersRef.make_label("0%", 10, BridgeThemeRef.COLOR_FRIENDLY)
	heat_hdr.add_child(eng_heat_label)
	add_child(heat_hdr)
	eng_heat_bar = ProgressBar.new()
	eng_heat_bar.min_value = 0.0
	eng_heat_bar.max_value = 100.0
	eng_heat_bar.show_percentage = false
	eng_heat_bar.custom_minimum_size = Vector2(0.0, 6.0)
	add_child(eng_heat_bar)

	add_child(HSeparator.new())
	add_child(BridgeUIHelpersRef.make_label("REACTOR POWER POSTURE", 10, BridgeThemeRef.COLOR_MUTED))
	var posture_row: HBoxContainer = HBoxContainer.new()
	posture_row.add_theme_constant_override("separation", 4)
	var posture_specs: Array[Dictionary] = [
		{"id": 0, "lbl": "● BALANCED", "col": BridgeThemeRef.COLOR_FRIENDLY, "tip": "Cools reactor heat (-4.5%/s); standard combat parameters."},
		{"id": 1, "lbl": "BRACE / PD", "col": BridgeThemeRef.COLOR_PREDICTION, "tip": "+22% PD kill rate, 25% sidewall damage reduction, 2x sidewall regen. Builds heat & slows tube reload."},
		{"id": 2, "lbl": "FLANK BURN", "col": BridgeThemeRef.COLOR_ALERT, "tip": "+35% Newtonian acceleration & +25% top speed for flanking/throating. Builds reactor heat."}
	]
	for ps in posture_specs:
		var pid: int = int(ps["id"])
		var pb: Button = BridgeUIHelpersRef.make_button(ps["lbl"], ps["col"])
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.tooltip_text = ps["tip"]
		pb.pressed.connect(func() -> void: power_posture_selected.emit(pid))
		posture_row.add_child(pb)
		power_posture_buttons[pid] = pb
	add_child(posture_row)
	add_child(BridgeUIHelpersRef.make_label("CHIEF ENGINEER ORDERS", 10, BridgeThemeRef.COLOR_MUTED))

	eng_sw_boost_btn = BridgeUIHelpersRef.make_button("SIDEWALL CAPACITOR BOOST", BridgeThemeRef.COLOR_GHOST)
	eng_sw_boost_btn.tooltip_text = "Routes emergency capacitor charge (+37.5 HP over 30s) into the presented sidewall. Adds +26% reactor heat; 90s cooldown."
	eng_sw_boost_btn.pressed.connect(func() -> void: sidewall_boost_requested.emit())
	add_child(eng_sw_boost_btn)
	eng_sw_boost_status = BridgeUIHelpersRef.make_label("", 10, BridgeThemeRef.COLOR_MUTED)
	eng_sw_boost_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(eng_sw_boost_status)

	eng_dc_btn = BridgeUIHelpersRef.make_button("DISPATCH DAMAGE CONTROL", BridgeThemeRef.COLOR_FRIENDLY)
	eng_dc_btn.tooltip_text = "Field-patches hull breaches up to 85% integrity (+0.38 HP/s). Slight thermal load while active."
	eng_dc_btn.pressed.connect(func() -> void: damage_control_toggled.emit())
	add_child(eng_dc_btn)
	eng_dc_status = BridgeUIHelpersRef.make_label("", 10, BridgeThemeRef.COLOR_MUTED)
	eng_dc_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(eng_dc_status)

	eng_tube_repair_btn = BridgeUIHelpersRef.make_button("REPAIR MISSILE TUBES", BridgeThemeRef.COLOR_ALERT)
	eng_tube_repair_btn.tooltip_text = "Dispatches ordnance repair crews to restore missile launch tubes knocked out by sidewall breaches."
	eng_tube_repair_btn.pressed.connect(func() -> void: tube_repair_toggled.emit())
	eng_tube_repair_btn.visible = false
	add_child(eng_tube_repair_btn)
	eng_tube_repair_status = BridgeUIHelpersRef.make_label("", 10, BridgeThemeRef.COLOR_ALERT)
	eng_tube_repair_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	eng_tube_repair_status.visible = false
	add_child(eng_tube_repair_status)

	eng_overdrive_btn = BridgeUIHelpersRef.make_button("REACTOR OVERDRIVE: OFF", BridgeThemeRef.COLOR_PREDICTION)
	eng_overdrive_btn.tooltip_text = "Boosts flagship thrust (+25%) and close-range laser output (+30%). Builds reactor heat; auto-trips at 95%."
	eng_overdrive_btn.pressed.connect(func() -> void: reactor_overdrive_toggled.emit())
	add_child(eng_overdrive_btn)
	eng_overdrive_status = BridgeUIHelpersRef.make_label("", 10, BridgeThemeRef.COLOR_MUTED)
	eng_overdrive_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(eng_overdrive_status)

	add_child(HSeparator.new())
	add_child(BridgeUIHelpersRef.make_label("SUBSYSTEMS", 10, BridgeThemeRef.COLOR_MUTED))
	for sub_spec in [
		["hull", "HULL PLATING"],
		["port_sw", "PORT SW EMITTER"],
		["stbd_sw", "STBD SW EMITTER"],
		["reactor", "MAIN REACTOR"],
		["fire_control", "FIRE-CONTROL ARRAY"]
	]:
		var skey: String = sub_spec[0]
		var sname: String = sub_spec[1]
		var srow: HBoxContainer = HBoxContainer.new()
		srow.add_theme_constant_override("separation", 6)
		var slbl: Label = BridgeUIHelpersRef.make_label(sname + ": 100%", 10, BridgeThemeRef.COLOR_FRIENDLY)
		slbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		srow.add_child(slbl)
		subsys_labels[skey] = slbl
		add_child(srow)


func refresh(ctx: Dictionary) -> void:
	var ctrl = ctx["controller"]
	var flag = ctx["flag"]
	var sim_now: float = float(ctx["sim_now"])
	if flag == null:
		return

	var hull_p: float = (flag.hull_hp / maxf(1.0, flag.max_hull_hp)) * 100.0
	var port_p: float = (flag.port_sidewall_hp / maxf(1.0, flag.max_sidewall_hp)) * 100.0
	var stbd_p: float = (flag.starboard_sidewall_hp / maxf(1.0, flag.max_sidewall_hp)) * 100.0
	var status_lines: Array[String] = [
		"WARSPITE HULL: %.0f%%" % hull_p,
		"PORT SIDEWALL: %.0f%%  ·  STBD: %.0f%%" % [port_p, stbd_p]
	]
	if flag.strike_tubes_damaged > 0:
		status_lines.append("MISSILE TUBES: %d/%d ONLINE [DAMAGED]" % [flag.get_active_strike_tubes(), flag.strike_tubes])
	var any_escort_dmg: bool = false
	for e_uid in ctrl.engine.units:
		var eu = ctrl.engine.units[e_uid]
		if eu.get_iff_name() == "FRIENDLY" and not eu.is_flagship:
			var eh: float = (eu.hull_hp / maxf(1.0, eu.max_hull_hp)) * 100.0
			var esw: float = (maxf(eu.port_sidewall_hp, eu.starboard_sidewall_hp) / maxf(1.0, eu.max_sidewall_hp)) * 100.0
			var sname: String = eu.display_name.split("(")[0].replace("RANS ", "").strip_edges().to_upper()
			if eu.get_status_name() == "DESTROYED":
				status_lines.append("%s: DESTROYED" % sname)
				any_escort_dmg = true
			else:
				var tag: String = " [BREACH]" if eh < 99.5 else ""
				if eh < 99.5 or esw < 99.5:
					any_escort_dmg = true
				status_lines.append("%s: HULL %.0f%% · SW %.0f%%%s" % [sname, eh, esw, tag])
	defense_status_label.text = "\n".join(status_lines)
	defense_status_label.add_theme_color_override("font_color", BridgeThemeRef.COLOR_ALERT if (hull_p < 50.0 or any_escort_dmg) else (BridgeThemeRef.COLOR_PREDICTION if hull_p < 85.0 else BridgeThemeRef.COLOR_FRIENDLY))

	engineering_outcome_label.text = (
		"STATUS: HULL BREACHES REPORTED — DISPATCH DC!" if hull_p < 85.0
		else ("STATUS: SIDEWALLS ABSORBING FIRE" if (port_p < 95.0 or stbd_p < 95.0) else "STATUS: ALL SYSTEMS NOMINAL")
	)
	engineering_outcome_label.add_theme_color_override("font_color", BridgeThemeRef.COLOR_ALERT if hull_p < 85.0 else BridgeThemeRef.COLOR_MUTED)

	var heat_v: float = maxf(ctrl.eng_reactor_heat, flag.reactor_heat)
	eng_heat_label.text = "%d%%%s" % [int(round(heat_v)), " [OVERHEAT]" if flag.reactor_overheated else ""]
	eng_heat_label.add_theme_color_override("font_color", BridgeThemeRef.COLOR_ALERT if (flag.reactor_overheated or heat_v >= 80.0) else (BridgeThemeRef.COLOR_PREDICTION if heat_v >= 50.0 else BridgeThemeRef.COLOR_FRIENDLY))
	eng_heat_bar.value = heat_v

	for p_id in power_posture_buttons:
		var p_btn: Button = power_posture_buttons[p_id]
		var is_sel: bool = (flag.power_posture == int(p_id))
		p_btn.disabled = (int(p_id) != 0 and flag.reactor_overheated)
		var base_lbl: String = "BALANCED" if int(p_id) == 0 else ("BRACE / PD" if int(p_id) == 1 else "FLANK BURN")
		p_btn.text = ("● " + base_lbl) if is_sel else base_lbl

	var sw_cd: float = maxf(0.0, ctrl.eng_sw_boost_ready_time - sim_now)
	eng_sw_boost_btn.disabled = (sw_cd > 0.5)
	eng_sw_boost_btn.text = "CAPACITOR COOLDOWN (%02d:%02d)" % [int(sw_cd) / 60, int(sw_cd) % 60] if sw_cd > 0.5 else "SIDEWALL CAPACITOR BOOST (+38 HP)"
	eng_sw_boost_status.text = "Ready to surge +38 HP into presented sidewall." if sw_cd <= 0.5 else "Capacitor banks cycling."

	var sw_blown: bool = (flag.port_sidewall_hp <= 0.0) or (flag.starboard_sidewall_hp <= 0.0)
	var need_dc: bool = (flag.hull_hp < flag.max_hull_hp * 0.90) or sw_blown or (flag.subsys_reactor_hp < 99.0) or (flag.subsys_fire_control_hp < 99.0)
	eng_dc_btn.disabled = (not need_dc and not ctrl.eng_dc_active)
	eng_dc_btn.text = "DAMAGE CONTROL: ACTIVE (PATCHING)" if ctrl.eng_dc_active else "DISPATCH DAMAGE CONTROL"
	eng_dc_status.text = "Patching hull & blown sidewall emitters." if ctrl.eng_dc_active else ("Sidewall collapsed or hull damaged — ready to dispatch." if (flag.hull_hp < flag.max_hull_hp * 0.90 or sw_blown) else "Available on hull damage or sidewall collapse.")

	var show_tube_repair: bool = (flag.strike_tubes_damaged > 0) or ctrl.eng_tube_repair_active
	eng_tube_repair_btn.visible = show_tube_repair
	if show_tube_repair:
		eng_tube_repair_btn.disabled = false
		if ctrl.eng_tube_repair_active:
			eng_tube_repair_btn.text = "REPAIRING MISSILE TUBES (%d/%d · %.0f%%)" % [
				flag.get_active_strike_tubes(),
				flag.strike_tubes,
				clampf(ctrl.eng_tube_repair_progress * 100.0, 0.0, 99.0)
			]
		else:
			eng_tube_repair_btn.text = "REPAIR MISSILE TUBES (%d OFFLINE)" % flag.strike_tubes_damaged
	eng_tube_repair_status.visible = show_tube_repair
	if show_tube_repair:
		eng_tube_repair_status.text = (
			"Ordnance crews restoring damaged launch tubes (%d/%d online)." % [flag.get_active_strike_tubes(), flag.strike_tubes]
			if ctrl.eng_tube_repair_active
			else "Sidewall breach knocked %d missile tube(s) out of order — dispatch repair crew." % flag.strike_tubes_damaged
		)
		eng_tube_repair_status.add_theme_color_override("font_color", BridgeThemeRef.COLOR_FRIENDLY if ctrl.eng_tube_repair_active else BridgeThemeRef.COLOR_ALERT)

	eng_overdrive_btn.disabled = false
	eng_overdrive_btn.text = "REACTOR OVERDRIVE: ON" if ctrl.eng_overdrive_active else "REACTOR OVERDRIVE: OFF"
	eng_overdrive_status.text = "Overdrive active — monitor reactor heat." if ctrl.eng_overdrive_active else "Ready for emergency thrust boost."

	var sub_vals: Dictionary = {
		"hull": hull_p,
		"port_sw": port_p,
		"stbd_sw": stbd_p,
		"reactor": flag.subsys_reactor_hp,
		"fire_control": flag.subsys_fire_control_hp
	}
	var sub_names: Dictionary = {
		"hull": "HULL PLATING",
		"port_sw": "PORT SW EMITTER",
		"stbd_sw": "STBD SW EMITTER",
		"reactor": "MAIN REACTOR",
		"fire_control": "FIRE-CONTROL"
	}
	for skey in subsys_labels:
		var hp_v: float = float(sub_vals.get(skey, 100.0))
		var sl: Label = subsys_labels[skey]
		sl.text = "%s: %.0f%%" % [sub_names[skey], hp_v]
		sl.add_theme_color_override("font_color", BridgeThemeRef.COLOR_ALERT if hp_v < 65.0 else (BridgeThemeRef.COLOR_PREDICTION if hp_v < 95.0 else BridgeThemeRef.COLOR_FRIENDLY))


func get_badge(badge_ctx: Dictionary) -> Dictionary:
	var ctrl = badge_ctx.get("controller", null)
	var flag = badge_ctx.get("flag", null)
	if ctrl == null or flag == null:
		return {"badge": "", "color": BridgeThemeRef.COLOR_PANEL_EDGE}
	var heat_v: float = maxf(ctrl.eng_reactor_heat, flag.reactor_heat)
	var tubes_dmg: bool = flag.strike_tubes_damaged > 0
	var tubes_rep: bool = ctrl.eng_tube_repair_active
	if flag.hull_hp < flag.max_hull_hp or heat_v >= 80.0 or (tubes_dmg and not tubes_rep):
		return {"badge": " !", "color": BridgeThemeRef.COLOR_ALERT}
	if tubes_rep or ctrl.eng_dc_active or ctrl.eng_overdrive_active:
		return {"badge": " •", "color": BridgeThemeRef.COLOR_GHOST if tubes_rep else BridgeThemeRef.COLOR_PREDICTION}
	return {"badge": "", "color": BridgeThemeRef.COLOR_PANEL_EDGE}
