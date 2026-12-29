class_name FlagCommsStation
extends VBoxContainer

# FLAG COMMS bridge station: individual escort stance tasking and
# Marine boarding shuttle dispatch.

const BridgeThemeRef = preload("res://scripts/ui/bridge_theme.gd")
const BridgeUIHelpersRef = preload("res://scripts/ui/bridge_ui_helpers.gd")

signal escort_stance_selected(unit_id: String, stance: int)
signal marine_boarding_requested()

var escort_tasking_box: VBoxContainer
var escort_stance_widgets: Dictionary = {}
var marine_boarding_button: Button
var marine_boarding_label: Label


func _init() -> void:
	BridgeUIHelpersRef.init_station_box(self)
	_build()


func _build() -> void:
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
