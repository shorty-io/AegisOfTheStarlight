class_name FlagCommsStation
extends VBoxContainer

# FLAG COMMS bridge station: individual escort stance tasking and
# Marine boarding shuttle dispatch.

const BridgeThemeRef = preload("res://scripts/ui/bridge_theme.gd")
const BridgeUIHelpersRef = preload("res://scripts/ui/bridge_ui_helpers.gd")

signal escort_stance_selected(unit_id: String, stance: int)
signal tf_directive_selected(tf_leader_id: String, directive: String)
signal tf_focus_toggled(tf_leader_id: String)
signal marine_boarding_requested()

var allied_tf_section: VBoxContainer
var allied_tf_box: VBoxContainer
var allied_tf_widgets: Dictionary = {}
var escort_tasking_box: VBoxContainer
var escort_stance_widgets: Dictionary = {}
var marine_boarding_button: Button
var marine_boarding_label: Label


func _init() -> void:
	BridgeUIHelpersRef.init_station_box(self)
	_build()


func _build() -> void:
	allied_tf_section = VBoxContainer.new()
	allied_tf_section.add_theme_constant_override("separation", 4)
	allied_tf_section.visible = false
	allied_tf_section.add_child(BridgeUIHelpersRef.make_label("ALLIED TASK FORCE COMMAND  (F1=TF 14.2 · F2=TF 14.4)", 10, Color(0.34, 0.74, 1.0)))
	allied_tf_box = VBoxContainer.new()
	allied_tf_box.add_theme_constant_override("separation", 4)
	allied_tf_section.add_child(allied_tf_box)
	allied_tf_section.add_child(HSeparator.new())
	add_child(allied_tf_section)

	add_child(BridgeUIHelpersRef.make_label("INDIVIDUAL ESCORT TASKING", 10, BridgeThemeRef.COLOR_MUTED))
	escort_tasking_box = VBoxContainer.new()
	escort_tasking_box.add_theme_constant_override("separation", 4)
	add_child(escort_tasking_box)

	add_child(HSeparator.new())
	add_child(BridgeUIHelpersRef.make_label("MARINE BOARDING & INTELLIGENCE", 10, BridgeThemeRef.COLOR_MUTED))
	marine_boarding_button = BridgeUIHelpersRef.make_button("DISPATCH MARINE BOARDING SHUTTLE", BridgeThemeRef.COLOR_PREDICTION)
	marine_boarding_button.pressed.connect(func() -> void: marine_boarding_requested.emit())
	add_child(marine_boarding_button)
	marine_boarding_label = BridgeUIHelpersRef.make_label("", 10, BridgeThemeRef.COLOR_MUTED)
	marine_boarding_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(marine_boarding_label)


func refresh(ctx: Dictionary) -> void:
	var ctrl = ctx["controller"]
	if ctrl == null:
		return

	# Allied Sister Task Force controls (e.g., TF 14.4 RANS Sovereign in Mission 08)
	var allied_tfs: Array[Dictionary] = ctrl.get_allied_task_forces()
	var focused_tf: String = str(ctx.get("focused_tf_id", ""))
	allied_tf_section.visible = not allied_tfs.is_empty()
	if not allied_tfs.is_empty():
		var tf_rebuild: bool = allied_tfs.size() != allied_tf_widgets.size()
		if not tf_rebuild:
			for tf in allied_tfs:
				if not allied_tf_widgets.has(str(tf["unit_id"])):
					tf_rebuild = true
					break
		if tf_rebuild:
			for ch in allied_tf_box.get_children():
				ch.queue_free()
			allied_tf_widgets.clear()
			for tf in allied_tfs:
				var tf_uid: String = str(tf["unit_id"])
				var card: VBoxContainer = VBoxContainer.new()
				card.add_theme_constant_override("separation", 4)
				var hdr_row: HBoxContainer = HBoxContainer.new()
				hdr_row.add_theme_constant_override("separation", 6)
				var hdr_lbl: Label = BridgeUIHelpersRef.make_label("", 10, Color(0.34, 0.74, 1.0))
				hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				hdr_row.add_child(hdr_lbl)
				var foc_btn: Button = BridgeUIHelpersRef.make_button("FOCUS NAV (F2)", BridgeThemeRef.COLOR_PREDICTION)
				foc_btn.custom_minimum_size.y = 22.0
				foc_btn.tooltip_text = "Focus this Task Force so Right-Click on the Holotank plots its waypoint (F1 returns to Warspite)."
				foc_btn.pressed.connect(func() -> void: tf_focus_toggled.emit(tf_uid))
				hdr_row.add_child(foc_btn)
				card.add_child(hdr_row)
				var dir_row: HBoxContainer = HBoxContainer.new()
				dir_row.add_theme_constant_override("separation", 4)
				var dir_btns: Dictionary = {}
				for dspec in [
					{"id": "HOLD_SECTOR", "t": "HOLD", "tip": "Hold current patrol boundary and engage hostiles entering Starlance range (7.5 lm)."},
					{"id": "INTERCEPT_TARGET", "t": "INTERCEPT", "tip": "Close on your selected hostile contact to Starlance firing range."},
					{"id": "PINCER_FLANK", "t": "PINCER", "tip": "Swing 75° off Warspite's axis for a two-group crossfire."},
					{"id": "SUPPORT_FLAGSHIP", "t": "SUPPORT", "tip": "Close on Warspite to reinforce TF 14.2's formation and PD screen."}
				]:
					var did: String = str(dspec["id"])
					var db: Button = BridgeUIHelpersRef.make_button(dspec["t"], Color(0.34, 0.74, 1.0))
					db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					db.custom_minimum_size.y = 24.0
					db.tooltip_text = str(dspec["tip"])
					db.pressed.connect(func() -> void: tf_directive_selected.emit(tf_uid, did))
					dir_row.add_child(db)
					dir_btns[did] = db
				card.add_child(dir_row)
				allied_tf_box.add_child(card)
				allied_tf_widgets[tf_uid] = {"label": hdr_lbl, "focus": foc_btn, "buttons": dir_btns}
		for tf in allied_tfs:
			var tf_uid: String = str(tf["unit_id"])
			if not allied_tf_widgets.has(tf_uid):
				continue
			var tw: Dictionary = allied_tf_widgets[tf_uid]
			var alive: bool = bool(tf["alive"])
			var is_foc: bool = (focused_tf == tf_uid)
			var ships_alive: int = (1 if alive else 0) + int(tf["escorts_alive"])
			var ships_tot: int = 1 + int(tf["escorts_total"])
			tw["label"].text = "%s · %d/%d SHIPS · HULL %.0f%% · STARLANCE %d/%d" % [
				str(tf["task_group_id"]), ships_alive, ships_tot, float(tf["hull_pct"]), int(tf["salvos"]), int(tf["salvos_max"])
			]
			tw["focus"].disabled = not alive
			tw["focus"].text = "● R-CLICK NAV (F1=WSP)" if is_foc else "FOCUS NAV (F2)"
			var cur_d: String = str(tf["directive"])
			for did in tw["buttons"]:
				var db: Button = tw["buttons"][did]
				db.disabled = not alive
				var base_t: String = "HOLD" if did == "HOLD_SECTOR" else ("INTERCEPT" if did == "INTERCEPT_TARGET" else ("PINCER" if did == "PINCER_FLANK" else "SUPPORT"))
				db.text = ("● " + base_t) if (alive and cur_d == did) else base_t

	# Individual escort tasking rows
	var escorts: Array[Dictionary] = ctrl.get_friendly_escorts()
	var need_rebuild: bool = escorts.size() != escort_stance_widgets.size()
	if not need_rebuild:
		for e in escorts:
			if not escort_stance_widgets.has(str(e["unit_id"])):
				need_rebuild = true
				break
	if need_rebuild:
		for ch in escort_tasking_box.get_children():
			ch.queue_free()
		escort_stance_widgets.clear()
		for e in escorts:
			var uid: String = str(e["unit_id"])
			var row: HBoxContainer = HBoxContainer.new()
			row.add_theme_constant_override("separation", 4)
			var short_nm: String = str(e["display_name"]).split("(")[0].replace("RANS ", "").strip_edges().to_upper()
			var lbl: Label = BridgeUIHelpersRef.make_label(short_nm, 10, BridgeThemeRef.COLOR_FRIENDLY)
			lbl.custom_minimum_size.x = 76.0
			row.add_child(lbl)
			var btns: Dictionary = {}
			for st_spec in [
				{"id": 0, "t": "SCREEN", "tip": "Tight formation (+8% extra PD screen for Warspite/VIP)."},
				{"id": 1, "t": "PICKET", "tip": "Pushes 1.75 lm ahead on active radar to uncover stealth contacts early."},
				{"id": 2, "t": "FLANK", "tip": "Swings wide 1.85 lm to strike enemy bow/stern throats & split enemy CMs."}
			]:
				var st_id: int = int(st_spec["id"])
				var sb: Button = BridgeUIHelpersRef.make_button(st_spec["t"], BridgeThemeRef.COLOR_GHOST)
				sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				sb.custom_minimum_size.y = 24.0
				sb.tooltip_text = st_spec["tip"]
				sb.pressed.connect(func() -> void: escort_stance_selected.emit(uid, st_id))
				row.add_child(sb)
				btns[st_id] = sb
			escort_tasking_box.add_child(row)
			escort_stance_widgets[uid] = {"label": lbl, "buttons": btns}
	for e in escorts:
		var uid: String = str(e["unit_id"])
		if not escort_stance_widgets.has(uid):
			continue
		var w: Dictionary = escort_stance_widgets[uid]
		var alive: bool = bool(e["alive"])
		var cur_st: int = int(e["stance"])
		var btns: Dictionary = w["buttons"]
		for sid in btns:
			var b: Button = btns[sid]
			b.disabled = not alive
			var nm: String = "SCREEN" if int(sid) == 0 else ("PICKET" if int(sid) == 1 else "FLANK")
			b.text = ("● " + nm) if (alive and cur_st == int(sid)) else nm

	# Marine boarding button & status
	var bs: Dictionary = ctrl.get_boarding_status()
	var b_st: String = str(bs.get("state", "UNAVAILABLE"))
	marine_boarding_button.disabled = not ctrl.can_dispatch_marines()
	if b_st == "COMPLETED":
		marine_boarding_button.text = "INTEL CAPTURED  ·  THE VAELOR HEGEMONY"
		marine_boarding_label.add_theme_color_override("font_color", BridgeThemeRef.COLOR_FRIENDLY)
	elif b_st == "IN_PROGRESS":
		marine_boarding_button.text = "BOARDING IN PROGRESS  (%.0f%%)" % (float(bs.get("progress", 0.0)) * 100.0)
		marine_boarding_label.add_theme_color_override("font_color", BridgeThemeRef.COLOR_PREDICTION)
	else:
		marine_boarding_button.text = "DISPATCH MARINE BOARDING SHUTTLE"
		marine_boarding_label.add_theme_color_override("font_color", BridgeThemeRef.COLOR_PREDICTION if ctrl.can_dispatch_marines() else BridgeThemeRef.COLOR_MUTED)
	marine_boarding_label.text = str(bs.get("text", ""))


func get_badge(badge_ctx: Dictionary) -> Dictionary:
	if bool(badge_ctx.get("can_board", false)):
		return {"badge": " !", "color": BridgeThemeRef.COLOR_ALERT}
	if bool(badge_ctx.get("boarding_underway", false)):
		return {"badge": " •", "color": BridgeThemeRef.COLOR_PREDICTION}
	return {"badge": "", "color": BridgeThemeRef.COLOR_PANEL_EDGE}
