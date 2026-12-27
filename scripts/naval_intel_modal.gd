class_name NavalIntelModal
extends Control

signal closed

const FactionDataRef = preload("res://scripts/resources/faction_data.gd")
const ShipDataRef = preload("res://scripts/resources/ship_data.gd")
const MissileDataRef = preload("res://scripts/resources/missile_data.gd")
const NavalIntelDBRef = preload("res://scripts/resources/naval_intel_db.gd")

const COLOR_BACKDROP: Color = Color(0.012, 0.022, 0.038, 0.90)
const COLOR_PANEL: Color = Color(0.042, 0.072, 0.112, 0.98)
const COLOR_CARD: Color = Color(0.030, 0.052, 0.084, 0.96)
const COLOR_EDGE: Color = Color(0.18, 0.36, 0.52, 0.92)
const COLOR_TEXT: Color = Color(0.90, 0.95, 0.99)
const COLOR_MUTED: Color = Color(0.55, 0.69, 0.79)
const COLOR_ACCENT: Color = Color(0.32, 0.84, 1.0)
const COLOR_GOLD: Color = Color(1.0, 0.82, 0.36)

const FACTION_ORDER: Array[String] = ["ALL", "RANS", "VHN", "CSDF", "KSDF", "USFN", "TDF", "VSDF", "ASHARI"]

var _factions: Dictionary = {}
var _ships: Dictionary = {}
var _weapons: Dictionary = {}
var _ship_order: Array[String] = []
var _weapon_order: Array[String] = []

var _category: String = "ships" # "ships" or "weapons"
var _faction_filter: String = "ALL"
var _selected_id: String = ""
var _search_query: String = ""
var _compare_vs_rans: bool = false

var _ships_btn: Button
var _weapons_btn: Button
var _compare_btn: Button
var _faction_buttons: Dictionary = {}
var _search_input: LineEdit
var _roster_box: VBoxContainer
var _detail_box: VBoxContainer


class IntelMetricBar extends Control:
	var fill_ratio: float = 0.0
	var fill_color: Color = Color(0.32, 0.84, 1.0)
	var tier: int = NavalIntelDBRef.Tier.CONFIRMED
	var ref_ratio: float = -1.0

	func _ready() -> void:
		custom_minimum_size = Vector2(120.0, 10.0)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func _draw() -> void:
		var rect: Rect2 = Rect2(Vector2.ZERO, size)
		draw_rect(rect, Color(0.02, 0.035, 0.058, 1.0), true)

		if tier == NavalIntelDBRef.Tier.UNCONFIRMED:
			# Diagonal hatched stripes for unknown/redacted telemetry
			var stripe_col: Color = Color(0.45, 0.58, 0.70, 0.24)
			var x: float = -size.y
			while x < size.x + size.y:
				draw_line(
					Vector2(x, size.y),
					Vector2(x + size.y, 0.0),
					stripe_col,
					1.5,
					true
				)
				x += 8.0
		elif tier == NavalIntelDBRef.Tier.ESTIMATED:
			var est_w: float = size.x * 0.56
			draw_rect(Rect2(Vector2.ZERO, Vector2(est_w, size.y)), Color(1.0, 0.80, 0.34, 0.42), true)
		else:
			var w: float = clampf(fill_ratio, 0.0, 1.0) * size.x
			if w > 0.0:
				draw_rect(Rect2(Vector2.ZERO, Vector2(w, size.y)), fill_color, true)

		if ref_ratio >= 0.0:
			var rx: float = clampf(ref_ratio, 0.0, 1.0) * size.x
			draw_line(Vector2(rx, 0.0), Vector2(rx, size.y), Color(0.32, 0.88, 1.0, 0.95), 2.0)

		draw_rect(rect, Color(0.18, 0.34, 0.48, 0.65), false, 1.0)


class IntelSilhouetteCanvas extends Control:
	var shape_kind: String = "cruiser"
	var accent_color: Color = Color(0.32, 0.84, 1.0)
	var is_unknown: bool = false

	func _ready() -> void:
		custom_minimum_size = Vector2(260.0, 136.0)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.018, 0.032, 0.055, 1.0), true)
		# Subtle tactical grid
		var gcol: Color = Color(0.18, 0.34, 0.48, 0.18)
		var step: float = 24.0
		var gx: float = step
		while gx < size.x:
			draw_line(Vector2(gx, 0.0), Vector2(gx, size.y), gcol, 1.0)
			gx += step
		var gy: float = step
		while gy < size.y:
			draw_line(Vector2(0.0, gy), Vector2(size.x, gy), gcol, 1.0)
			gy += step

		var cx: float = size.x * 0.5
		var cy: float = size.y * 0.5
		var col: Color = Color(0.54, 0.64, 0.74, 0.85) if is_unknown else accent_color
		var fill: Color = Color(col.r, col.g, col.b, 0.14)

		var pts: PackedVector2Array
		if shape_kind == "missile":
			pts = PackedVector2Array([
				Vector2(cx - 82, cy),
				Vector2(cx - 58, cy - 12),
				Vector2(cx + 58, cy - 10),
				Vector2(cx + 88, cy),
				Vector2(cx + 58, cy + 10),
				Vector2(cx - 58, cy + 12)
			])
		elif shape_kind == "BB" or shape_kind == "LHA":
			pts = PackedVector2Array([
				Vector2(cx - 98, cy),
				Vector2(cx - 72, cy - 28),
				Vector2(cx + 52, cy - 24),
				Vector2(cx + 102, cy),
				Vector2(cx + 52, cy + 24),
				Vector2(cx - 72, cy + 28)
			])
		elif shape_kind == "BC" or shape_kind == "CA":
			pts = PackedVector2Array([
				Vector2(cx - 92, cy),
				Vector2(cx - 64, cy - 22),
				Vector2(cx + 48, cy - 19),
				Vector2(cx + 96, cy),
				Vector2(cx + 48, cy + 19),
				Vector2(cx - 64, cy + 22)
			])
		else:
			pts = PackedVector2Array([
				Vector2(cx - 78, cy),
				Vector2(cx - 42, cy - 16),
				Vector2(cx + 46, cy - 12),
				Vector2(cx + 82, cy),
				Vector2(cx + 46, cy + 12),
				Vector2(cx - 42, cy + 16)
			])

		draw_colored_polygon(pts, fill)
		var closed_pts: PackedVector2Array = pts.duplicate()
		closed_pts.append(pts[0])
		draw_polyline(closed_pts, col, 1.8, true)

		var font: Font = ThemeDB.fallback_font
		if is_unknown:
			draw_string(
				font,
				Vector2(cx - 32.0, cy + 5.0),
				"?  ?  ?",
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				16,
				Color(0.82, 0.90, 0.96, 0.90)
			)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_catalogs()
	_build_ui()
	refresh_view()


func _load_catalogs() -> void:
	_factions = FactionDataRef.create_default_factions()
	_ships = ShipDataRef.create_catalog()
	_weapons = MissileDataRef.create_catalog()
	_ship_order.clear()
	for sid in _ships:
		_ship_order.append(str(sid))
	_weapon_order.clear()
	for wid in _weapons:
		_weapon_order.append(str(wid))


func _get_campaign() -> Node:
	return get_node_or_null("/root/CampaignState")


func open_for_faction(faction_id: String = "ALL", category: String = "ships") -> void:
	_faction_filter = faction_id if FACTION_ORDER.has(faction_id) else "ALL"
	_category = "weapons" if category == "weapons" else "ships"
	_search_query = ""
	if is_instance_valid(_search_input):
		_search_input.text = ""
	visible = true
	refresh_view()


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_close_modal()
		get_viewport().set_input_as_handled()


func _close_modal() -> void:
	visible = false
	closed.emit()


func _make_style(fill: Color, edge: Color, radius: int = 6, pad: int = 8) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = edge
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb


func _make_label(txt: String, font_size: int, col: Color, wrap: bool = false) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _make_button(txt: String, accent: Color) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.add_theme_font_size_override("font_size", 11)
	b.add_theme_color_override("font_color", COLOR_TEXT)
	b.add_theme_stylebox_override("normal", _make_style(Color(0.055, 0.095, 0.145), accent, 5, 6))
	b.add_theme_stylebox_override("hover", _make_style(Color(0.09, 0.15, 0.22), accent.lightened(0.2), 5, 6))
	b.add_theme_stylebox_override("pressed", _make_style(Color(0.12, 0.20, 0.28), accent, 5, 6))
	return b


func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = COLOR_BACKDROP
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var frame: PanelContainer = PanelContainer.new()
	frame.anchor_left = 0.04
	frame.anchor_top = 0.04
	frame.anchor_right = 0.96
	frame.anchor_bottom = 0.96
	frame.add_theme_stylebox_override("panel", _make_style(COLOR_PANEL, COLOR_EDGE, 8, 12))
	add_child(frame)

	var root_col: VBoxContainer = VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 8)
	frame.add_child(root_col)

	# --- HEADER ---
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	root_col.add_child(header)

	var title_box: VBoxContainer = VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	title_box.add_child(_make_label("RNI NAVAL INTELLIGENCE COMPENDIUM", 15, COLOR_TEXT))
	title_box.add_child(_make_label(
		"REPUBLIC NAVAL INTELLIGENCE (RNI)  ·  FACTION HULLS, ORDNANCE & SENSOR TELEMETRY",
		10,
		COLOR_MUTED
	))
	header.add_child(title_box)

	_ships_btn = _make_button("SHIPS (%d)" % _ship_order.size(), COLOR_ACCENT)
	_ships_btn.custom_minimum_size = Vector2(104.0, 32.0)
	_ships_btn.pressed.connect(func() -> void:
		_category = "ships"
		refresh_view()
	)
	header.add_child(_ships_btn)

	_weapons_btn = _make_button("WEAPONS (%d)" % _weapon_order.size(), COLOR_ACCENT)
	_weapons_btn.custom_minimum_size = Vector2(118.0, 32.0)
	_weapons_btn.pressed.connect(func() -> void:
		_category = "weapons"
		refresh_view()
	)
	header.add_child(_weapons_btn)

	_compare_btn = _make_button("COMPARE VS RANS", COLOR_ACCENT)
	_compare_btn.custom_minimum_size = Vector2(138.0, 32.0)
	_compare_btn.tooltip_text = "Overlay Republic baseline reference markers on all metric bars."
	_compare_btn.pressed.connect(func() -> void:
		_compare_vs_rans = not _compare_vs_rans
		refresh_view()
	)
	header.add_child(_compare_btn)

	var close_btn: Button = _make_button("SECTOR MAP (ESC)", COLOR_GOLD)
	close_btn.custom_minimum_size = Vector2(138.0, 32.0)
	close_btn.pressed.connect(_close_modal)
	header.add_child(close_btn)

	# --- FACTION FILTER STRIP ---
	var fbar_panel: PanelContainer = PanelContainer.new()
	fbar_panel.add_theme_stylebox_override("panel", _make_style(COLOR_CARD, COLOR_EDGE, 6, 6))
	root_col.add_child(fbar_panel)

	var frow: HBoxContainer = HBoxContainer.new()
	frow.add_theme_constant_override("separation", 6)
	fbar_panel.add_child(frow)
	frow.add_child(_make_label("FACTION:", 10, COLOR_MUTED))

	for fid in FACTION_ORDER:
		var lbl: String = "ALL"
		var col: Color = COLOR_ACCENT
		if fid != "ALL" and _factions.has(fid):
			var f_res: Resource = _factions[fid]
			lbl = "%s" % f_res.navy_prefix
			col = f_res.color
		var fb: Button = _make_button(lbl, col)
		fb.pressed.connect(func() -> void:
			_faction_filter = fid
			refresh_view()
		)
		frow.add_child(fb)
		_faction_buttons[fid] = fb

	# --- MAIN MASTER-DETAIL SPLIT ---
	var body: HBoxContainer = HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_col.add_child(body)

	# Left Roster
	var roster_panel: PanelContainer = PanelContainer.new()
	roster_panel.custom_minimum_size.x = 300.0
	roster_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roster_panel.add_theme_stylebox_override("panel", _make_style(COLOR_CARD, COLOR_EDGE, 6, 8))
	body.add_child(roster_panel)

	var roster_col: VBoxContainer = VBoxContainer.new()
	roster_col.add_theme_constant_override("separation", 6)
	roster_panel.add_child(roster_col)

	_search_input = LineEdit.new()
	_search_input.placeholder_text = "Filter hull, class, or ordnance..."
	_search_input.add_theme_font_size_override("font_size", 11)
	_search_input.text_changed.connect(func(new_txt: String) -> void:
		_search_query = new_txt
		refresh_view()
	)
	roster_col.add_child(_search_input)

	var roster_scroll: ScrollContainer = ScrollContainer.new()
	roster_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	roster_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roster_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roster_col.add_child(roster_scroll)

	_roster_box = VBoxContainer.new()
	_roster_box.add_theme_constant_override("separation", 5)
	_roster_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roster_scroll.add_child(_roster_box)

	# Right Detail Dossier
	var detail_panel: PanelContainer = PanelContainer.new()
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_panel.add_theme_stylebox_override("panel", _make_style(COLOR_CARD, COLOR_EDGE, 6, 12))
	body.add_child(detail_panel)

	var detail_scroll: ScrollContainer = ScrollContainer.new()
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_panel.add_child(detail_scroll)

	_detail_box = VBoxContainer.new()
	_detail_box.add_theme_constant_override("separation", 10)
	_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.add_child(_detail_box)

	# --- FOOTER INTEL LEGEND ---
	var footer: PanelContainer = PanelContainer.new()
	footer.add_theme_stylebox_override("panel", _make_style(COLOR_CARD, COLOR_EDGE, 6, 6))
	root_col.add_child(footer)

	var leg: HBoxContainer = HBoxContainer.new()
	leg.add_theme_constant_override("separation", 14)
	footer.add_child(leg)
	leg.add_child(_make_label("INTEL TIERS:", 10, COLOR_TEXT))
	leg.add_child(_make_label("● CONFIRMED (Own/Friendly, Mission Intel, or Marine Boarding)", 10, NavalIntelDBRef.get_tier_color(NavalIntelDBRef.Tier.CONFIRMED)))
	leg.add_child(_make_label("● PARTIAL (Observed)", 10, NavalIntelDBRef.get_tier_color(NavalIntelDBRef.Tier.PARTIAL)))
	leg.add_child(_make_label("● ESTIMATED (~Range)", 10, NavalIntelDBRef.get_tier_color(NavalIntelDBRef.Tier.ESTIMATED)))
	leg.add_child(_make_label("● UNCONFIRMED (???)", 10, NavalIntelDBRef.get_tier_color(NavalIntelDBRef.Tier.UNCONFIRMED)))


func _get_filtered_ids() -> Array[String]:
	var q: String = _search_query.strip_edges().to_lower()
	var ids: Array[String] = _ship_order if _category == "ships" else _weapon_order
	var out: Array[String] = []
	for id in ids:
		var item: Resource = _ships[id] if _category == "ships" else _weapons[id]
		var fid: String = str(item.faction_id)
		if _faction_filter != "ALL" and fid != _faction_filter:
			continue
		if not q.is_empty():
			var haystack: String = (str(item.display_name) + " " + fid).to_lower()
			if _category == "ships":
				haystack += " " + str(item.hull_class).to_lower() + " " + str(item.class_name_label).to_lower()
			if _factions.has(fid):
				haystack += " " + str(_factions[fid].display_name).to_lower()
			if not haystack.contains(q):
				continue
		out.append(id)
	return out


func refresh_view() -> void:
	if not is_instance_valid(_roster_box):
		return

	# Style category & compare toggles
	var active_fill: Color = Color(0.12, 0.28, 0.40, 0.98)
	var idle_fill: Color = Color(0.05, 0.085, 0.13, 0.96)
	_ships_btn.add_theme_stylebox_override("normal", _make_style(active_fill if _category == "ships" else idle_fill, COLOR_ACCENT if _category == "ships" else COLOR_EDGE, 5, 6))
	_weapons_btn.add_theme_stylebox_override("normal", _make_style(active_fill if _category == "weapons" else idle_fill, COLOR_ACCENT if _category == "weapons" else COLOR_EDGE, 5, 6))
	_compare_btn.add_theme_stylebox_override("normal", _make_style(active_fill if _compare_vs_rans else idle_fill, COLOR_ACCENT if _compare_vs_rans else COLOR_EDGE, 5, 6))

	# Style faction filter buttons
	for fid in _faction_buttons:
		var btn: Button = _faction_buttons[fid]
		var active: bool = (fid == _faction_filter)
		var col: Color = COLOR_ACCENT
		if fid != "ALL" and _factions.has(fid):
			col = _factions[fid].color
		var fill: Color = Color(col.r * 0.24, col.g * 0.24, col.b * 0.24, 0.96) if active else idle_fill
		btn.add_theme_stylebox_override("normal", _make_style(fill, col if active else COLOR_EDGE, 5, 6))

	var filtered: Array[String] = _get_filtered_ids()
	if not filtered.has(_selected_id):
		_selected_id = filtered[0] if not filtered.is_empty() else ""

	var camp: Node = _get_campaign()

	# Populate roster
	for c in _roster_box.get_children():
		c.queue_free()

	if filtered.is_empty():
		var empty_lbl: Label = _make_label(
			"No %s intelligence records on file for this filter." % ("hull" if _category == "ships" else "ordnance"),
			11,
			COLOR_MUTED,
			true
		)
		_roster_box.add_child(empty_lbl)
	else:
		for id in filtered:
			var is_weapon: bool = (_category == "weapons")
			var item: Resource = _weapons[id] if is_weapon else _ships[id]
			var fid: String = str(item.faction_id)
			var fac: Resource = _factions.get(fid, null)
			var fcol: Color = fac.color if fac != null else COLOR_ACCENT
			var intel: Dictionary = NavalIntelDBRef.get_weapon_intel(item, camp) if is_weapon else NavalIntelDBRef.get_ship_intel(item, camp)
			var tier: int = int(intel["tier"])
			var tcol: Color = NavalIntelDBRef.get_tier_color(tier)
			var tname: String = NavalIntelDBRef.get_tier_name(tier)
			var title_txt: String = "[CLASSIFIED PROTOTYPE]" if bool(intel.get("classified_title", false)) else str(item.display_name)
			var tag_txt: String = ("CM" if bool(item.is_counter_missile) else "MSL") if is_weapon else str(item.hull_class)
			var sel: bool = (id == _selected_id)

			var row_btn: Button = Button.new()
			row_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			row_btn.text = "%s  [%s]\n%s  ·  %s" % [
				title_txt,
				tag_txt,
				fac.navy_prefix if fac != null else fid,
				tname
			]
			row_btn.add_theme_font_size_override("font_size", 11)
			row_btn.add_theme_color_override("font_color", COLOR_TEXT if sel else tcol.lerp(COLOR_TEXT, 0.55))
			var row_fill: Color = Color(fcol.r * 0.22, fcol.g * 0.22, fcol.b * 0.22, 0.96) if sel else Color(0.038, 0.065, 0.10, 0.92)
			row_btn.add_theme_stylebox_override("normal", _make_style(row_fill, fcol if sel else COLOR_EDGE, 5, 7))
			row_btn.add_theme_stylebox_override("hover", _make_style(Color(0.08, 0.13, 0.20, 0.96), fcol, 5, 7))
			row_btn.pressed.connect(func() -> void:
				_selected_id = id
				refresh_view()
			)
			_roster_box.add_child(row_btn)

	_render_detail_pane(camp)


func _render_detail_pane(camp: Node) -> void:
	for c in _detail_box.get_children():
		c.queue_free()

	if _selected_id.is_empty():
		_detail_box.add_child(_make_label("Select a ship or weapon system from the roster to inspect RNI intelligence.", 12, COLOR_MUTED, true))
		return

	var is_weapon: bool = (_category == "weapons")
	var item: Resource = _weapons.get(_selected_id, null) if is_weapon else _ships.get(_selected_id, null)
	if item == null:
		return

	var fid: String = str(item.faction_id)
	var fac: Resource = _factions.get(fid, null)
	var fcol: Color = fac.color if fac != null else COLOR_ACCENT
	var intel: Dictionary = NavalIntelDBRef.get_weapon_intel(item, camp) if is_weapon else NavalIntelDBRef.get_ship_intel(item, camp)
	var tier: int = int(intel["tier"])
	var tcol: Color = NavalIntelDBRef.get_tier_color(tier)
	var tname: String = NavalIntelDBRef.get_tier_name(tier)
	var is_unknown: bool = (tier == NavalIntelDBRef.Tier.UNCONFIRMED)
	var title_txt: String = "[CLASSIFIED BUWEAPS PROTOTYPE]" if bool(intel.get("classified_title", false)) else str(item.display_name)

	# --- TOP HEADER + CONCEPT ARTWORK ---
	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 14)
	_detail_box.add_child(top_row)

	var info_col: VBoxContainer = VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.add_theme_constant_override("separation", 5)
	top_row.add_child(info_col)

	var badge_row: HBoxContainer = HBoxContainer.new()
	badge_row.add_theme_constant_override("separation", 8)
	info_col.add_child(badge_row)

	var f_badge: PanelContainer = PanelContainer.new()
	f_badge.add_theme_stylebox_override("panel", _make_style(Color(fcol.r * 0.18, fcol.g * 0.18, fcol.b * 0.18), fcol, 4, 4))
	var tag_suffix: String = ("COUNTER-MISSILE" if bool(item.is_counter_missile) else "STRIKE MISSILE") if is_weapon else str(item.hull_class)
	f_badge.add_child(_make_label("%s  ·  %s" % [fac.navy_prefix if fac != null else fid, tag_suffix], 10, fcol))
	badge_row.add_child(f_badge)

	var t_badge: PanelContainer = PanelContainer.new()
	t_badge.add_theme_stylebox_override("panel", _make_style(Color(tcol.r * 0.15, tcol.g * 0.15, tcol.b * 0.15), tcol, 4, 4))
	t_badge.add_child(_make_label("INTEL: " + tname, 10, tcol))
	badge_row.add_child(t_badge)

	info_col.add_child(_make_label(title_txt, 18, COLOR_TEXT, true))
	if not is_weapon:
		var cls_txt: String = "Class Designation: ???" if is_unknown else ("%s  —  %s" % [str(item.class_name_label), str(item.role)])
		info_col.add_child(_make_label(cls_txt, 11, COLOR_MUTED, true))
	info_col.add_child(_make_label("Intel Source: " + str(intel["source"]), 11, COLOR_TEXT, true))

	# Concept Art or Tactical Wireframe Box
	var art_frame: PanelContainer = PanelContainer.new()
	art_frame.custom_minimum_size = Vector2(280.0, 154.0)
	art_frame.add_theme_stylebox_override("panel", _make_style(Color(0.015, 0.028, 0.048), fcol if not is_unknown else COLOR_EDGE, 6, 4))
	top_row.add_child(art_frame)

	var art_stack: Control = Control.new()
	art_stack.custom_minimum_size = Vector2(272.0, 146.0)
	art_frame.add_child(art_stack)

	var tex: Texture2D = NavalIntelDBRef.get_concept_texture(_selected_id, is_weapon)
	if tex != null:
		var trect: TextureRect = TextureRect.new()
		trect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		trect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		trect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		trect.texture = tex
		if is_unknown:
			trect.modulate = Color(0.16, 0.20, 0.26, 0.68)
		art_stack.add_child(trect)
		if is_unknown:
			var red_lbl: Label = _make_label("REDACTED  ·  ? ? ?", 13, Color(0.86, 0.92, 0.98, 0.92))
			red_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			red_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			red_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			art_stack.add_child(red_lbl)
	else:
		var sil: IntelSilhouetteCanvas = IntelSilhouetteCanvas.new()
		sil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sil.shape_kind = "missile" if is_weapon else str(item.hull_class)
		sil.accent_color = fcol
		sil.is_unknown = is_unknown
		art_stack.add_child(sil)

	_detail_box.add_child(HSeparator.new())

	if is_weapon:
		_render_weapon_metrics(item, tier, fcol)
	else:
		_render_ship_metrics(item, tier, fcol)

	# --- RNI TACTICAL ASSESSMENT ---
	var note_panel: PanelContainer = PanelContainer.new()
	note_panel.add_theme_stylebox_override("panel", _make_style(Color(0.025, 0.045, 0.072), COLOR_EDGE, 6, 10))
	var note_col: VBoxContainer = VBoxContainer.new()
	note_col.add_theme_constant_override("separation", 4)
	note_col.add_child(_make_label("RNI TACTICAL ASSESSMENT", 10, COLOR_MUTED))
	note_col.add_child(_make_label(NavalIntelDBRef.get_tactical_note(_selected_id, tier, is_weapon), 11, COLOR_TEXT, true))
	note_panel.add_child(note_col)
	_detail_box.add_child(note_panel)


func _make_metric_card(title: String) -> VBoxContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.026, 0.046, 0.075), COLOR_EDGE, 6, 10))
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.add_child(_make_label(title, 10, COLOR_MUTED))
	panel.add_child(box)
	return box


func _add_metric_row(
	parent_box: VBoxContainer,
	label_txt: String,
	resolved: Dictionary,
	max_val: float,
	bar_color: Color,
	ref_raw: float = -1.0,
	ref_txt: String = ""
) -> void:
	var row_col: VBoxContainer = VBoxContainer.new()
	row_col.add_theme_constant_override("separation", 2)

	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	var name_l: Label = _make_label(label_txt, 11, COLOR_MUTED)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_l)

	if _compare_vs_rans and not ref_txt.is_empty():
		top.add_child(_make_label("vs " + ref_txt, 10, COLOR_ACCENT))

	var m_tier: int = int(resolved["tier"])
	var val_col: Color = COLOR_TEXT
	if m_tier == NavalIntelDBRef.Tier.UNCONFIRMED:
		val_col = COLOR_MUTED
	elif m_tier == NavalIntelDBRef.Tier.ESTIMATED:
		val_col = COLOR_GOLD
	top.add_child(_make_label(str(resolved["text"]), 11, val_col))
	row_col.add_child(top)

	var bar: IntelMetricBar = IntelMetricBar.new()
	bar.tier = m_tier
	bar.fill_color = bar_color
	if resolved["raw"] != null and max_val > 0.0:
		bar.fill_ratio = float(resolved["raw"]) / max_val
	if _compare_vs_rans and ref_raw >= 0.0 and max_val > 0.0:
		bar.ref_ratio = ref_raw / max_val
	row_col.add_child(bar)

	parent_box.add_child(row_col)


func _render_ship_metrics(ship: Resource, tier: int, fcol: Color) -> void:
	var sid: String = str(ship.ship_id)
	var ref: Resource = _ships.get("rans_warspite_cl", null)

	var grid_top: HBoxContainer = HBoxContainer.new()
	grid_top.add_theme_constant_override("separation", 10)
	_detail_box.add_child(grid_top)

	# Card 1: Survivability & Sidewalls
	var surv_box: VBoxContainer = _make_metric_card("SURVIVABILITY & SIDEWALLS")
	grid_top.add_child(surv_box.get_parent())

	_add_metric_row(
		surv_box, "Hull Structure",
		NavalIntelDBRef.resolve_metric(sid, tier, "max_hull_hp", ship.max_hull_hp, "%.0f HP" % ship.max_hull_hp, true, false),
		340.0, fcol, ref.max_hull_hp if ref else -1.0, "%.0f" % ref.max_hull_hp if ref else ""
	)
	_add_metric_row(
		surv_box, "Sidewall Capacity",
		NavalIntelDBRef.resolve_metric(sid, tier, "max_sidewall_hp", ship.max_sidewall_hp, "%.0f HP" % ship.max_sidewall_hp, true, false),
		260.0, fcol, ref.max_sidewall_hp if ref else -1.0, "%.0f" % ref.max_sidewall_hp if ref else ""
	)
	_add_metric_row(
		surv_box, "Hull Armor Rating",
		NavalIntelDBRef.resolve_metric(sid, tier, "armor_rating", ship.armor_rating, "%.0f%%" % (ship.armor_rating * 100.0), false, false),
		0.75, fcol, ref.armor_rating if ref else -1.0, "%.0f%%" % (ref.armor_rating * 100.0) if ref else ""
	)
	_add_metric_row(
		surv_box, "Sidewall Regen",
		NavalIntelDBRef.resolve_metric(sid, tier, "sidewall_regen_per_s", ship.sidewall_regen_per_s, "%.1f%%/s" % (ship.sidewall_regen_per_s * 100.0), false, false),
		0.08, fcol, ref.sidewall_regen_per_s if ref else -1.0, "%.1f%%/s" % (ref.sidewall_regen_per_s * 100.0) if ref else ""
	)

	# Card 2: Propulsion & Sensors
	var prop_box: VBoxContainer = _make_metric_card("PROPULSION & SENSORS")
	grid_top.add_child(prop_box.get_parent())

	_add_metric_row(
		prop_box, "Max Acceleration",
		NavalIntelDBRef.resolve_metric(sid, tier, "max_acceleration_g", ship.max_acceleration_g, "%.0f G" % ship.max_acceleration_g, true, false),
		650.0, fcol, ref.max_acceleration_g if ref else -1.0, "%.0f G" % ref.max_acceleration_g if ref else ""
	)
	_add_metric_row(
		prop_box, "Turnover Time",
		NavalIntelDBRef.resolve_metric(sid, tier, "turnover_time_s", ship.turnover_time_s, "%.0f s" % ship.turnover_time_s, false, false),
		40.0, fcol, ref.turnover_time_s if ref else -1.0, "%.0f s" % ref.turnover_time_s if ref else ""
	)
	_add_metric_row(
		prop_box, "Passive Sensor",
		NavalIntelDBRef.resolve_metric(sid, tier, "sensor_strength_passive", ship.sensor_strength_passive, "%.1f" % ship.sensor_strength_passive, false, false),
		18.0, fcol, ref.sensor_strength_passive if ref else -1.0, "%.1f" % ref.sensor_strength_passive if ref else ""
	)
	_add_metric_row(
		prop_box, "Active Sensor",
		NavalIntelDBRef.resolve_metric(sid, tier, "sensor_strength_active", ship.sensor_strength_active, "%.1f" % ship.sensor_strength_active, false, false),
		28.0, fcol, ref.sensor_strength_active if ref else -1.0, "%.1f" % ref.sensor_strength_active if ref else ""
	)

	# Card 3: Broadside Ordnance & Point Defense
	var ord_box: VBoxContainer = _make_metric_card("BROADSIDE ORDNANCE & POINT DEFENSE")
	_detail_box.add_child(ord_box.get_parent())

	var ord_cols: HBoxContainer = HBoxContainer.new()
	ord_cols.add_theme_constant_override("separation", 16)
	ord_box.add_child(ord_cols)

	var left_o: VBoxContainer = VBoxContainer.new()
	left_o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_o.add_theme_constant_override("separation", 6)
	ord_cols.add_child(left_o)

	var right_o: VBoxContainer = VBoxContainer.new()
	right_o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_o.add_theme_constant_override("separation", 6)
	ord_cols.add_child(right_o)

	_add_metric_row(
		left_o, "Broadside Tubes",
		NavalIntelDBRef.resolve_metric(sid, tier, "broadside_tubes", float(ship.broadside_tubes), "%d tubes" % ship.broadside_tubes, true, false),
		16.0, fcol, float(ref.broadside_tubes) if ref else -1.0, "%d" % ref.broadside_tubes if ref else ""
	)
	_add_metric_row(
		left_o, "Missile Magazine",
		NavalIntelDBRef.resolve_metric(sid, tier, "missile_magazine_capacity", float(ship.missile_magazine_capacity), "%d rds" % ship.missile_magazine_capacity, false, false),
		120.0, fcol, float(ref.missile_magazine_capacity) if ref else -1.0, "%d" % ref.missile_magazine_capacity if ref else ""
	)
	_add_metric_row(
		right_o, "Tube Reload Cycle",
		NavalIntelDBRef.resolve_metric(sid, tier, "tube_reload_seconds", ship.tube_reload_seconds, "%.0f s" % ship.tube_reload_seconds, false, false),
		32.0, fcol, ref.tube_reload_seconds if ref else -1.0, "%.0f s" % ref.tube_reload_seconds if ref else ""
	)
	_add_metric_row(
		right_o, "Base Point Defense",
		NavalIntelDBRef.resolve_metric(sid, tier, "base_pd_probability", ship.base_pd_probability, "%.0f%%" % (ship.base_pd_probability * 100.0), false, false),
		0.50, fcol, ref.base_pd_probability if ref else -1.0, "%.0f%%" % (ref.base_pd_probability * 100.0) if ref else ""
	)

	var pri_msl_res: Resource = _weapons.get(str(ship.primary_missile_id), null)
	var cm_msl_res: Resource = _weapons.get(str(ship.counter_missile_id), null)
	var pri_name: String = str(pri_msl_res.display_name) if pri_msl_res != null else str(ship.primary_missile_id)
	var cm_name: String = str(cm_msl_res.display_name) if cm_msl_res != null else str(ship.counter_missile_id)
	var pri_resolved: Dictionary = NavalIntelDBRef.resolve_metric(sid, tier, "primary_missile_id", pri_name, pri_name, true, false)
	var cm_resolved: Dictionary = NavalIntelDBRef.resolve_metric(sid, tier, "counter_missile_id", cm_name, cm_name, false, false)

	ord_box.add_child(HSeparator.new())
	ord_box.add_child(_make_label(
		"Primary Ordnance: %s    ·    Counter-Missile: %s" % [str(pri_resolved["text"]), str(cm_resolved["text"])],
		11,
		COLOR_TEXT,
		true
	))


func _render_weapon_metrics(msl: Resource, tier: int, fcol: Color) -> void:
	var mid: String = str(msl.missile_id)
	var ref_key: String = "rans_sparrow_cm" if bool(msl.is_counter_missile) else "rans_starlance"
	var ref: Resource = _weapons.get(ref_key, null)

	var grid: HBoxContainer = HBoxContainer.new()
	grid.add_theme_constant_override("separation", 10)
	_detail_box.add_child(grid)

	# Card 1: Kinematics & Envelope
	var kin_box: VBoxContainer = _make_metric_card("KINEMATICS & FLIGHT ENVELOPE")
	grid.add_child(kin_box.get_parent())

	_add_metric_row(
		kin_box, "Max Powered Range",
		NavalIntelDBRef.resolve_metric(mid, tier, "max_range_lm", msl.max_range_lm, "%.1f lm" % msl.max_range_lm, true, true),
		11.0, fcol, ref.max_range_lm if ref else -1.0, "%.1f lm" % ref.max_range_lm if ref else ""
	)
	_add_metric_row(
		kin_box, "Peak Velocity",
		NavalIntelDBRef.resolve_metric(mid, tier, "speed_c", msl.speed_c, "%.2f c" % msl.speed_c, true, true),
		0.65, fcol, ref.speed_c if ref else -1.0, "%.2f c" % ref.speed_c if ref else ""
	)
	_add_metric_row(
		kin_box, "Drive Acceleration",
		NavalIntelDBRef.resolve_metric(mid, tier, "acceleration_g", msl.acceleration_g, "%.0fk G" % (msl.acceleration_g / 1000.0), true, true),
		70000.0, fcol, ref.acceleration_g if ref else -1.0, "%.0fk G" % (ref.acceleration_g / 1000.0) if ref else ""
	)
	_add_metric_row(
		kin_box, "Drive Stages",
		NavalIntelDBRef.resolve_metric(mid, tier, "drive_stages", float(msl.drive_stages), "%d-Stage" % msl.drive_stages, true, true),
		3.0, fcol, float(ref.drive_stages) if ref else -1.0, "%d-Stage" % ref.drive_stages if ref else ""
	)

	# Card 2: Warhead & Terminal Guidance
	var war_box: VBoxContainer = _make_metric_card("WARHEAD & TERMINAL GUIDANCE")
	grid.add_child(war_box.get_parent())

	_add_metric_row(
		war_box, "Warhead Damage",
		NavalIntelDBRef.resolve_metric(mid, tier, "warhead_damage", msl.warhead_damage, "%.0f" % msl.warhead_damage, false, true),
		70.0, fcol, ref.warhead_damage if ref else -1.0, "%.0f" % ref.warhead_damage if ref else ""
	)
	_add_metric_row(
		war_box, "Armor Penetration",
		NavalIntelDBRef.resolve_metric(mid, tier, "armor_penetration", msl.armor_penetration, "%.0f%%" % (msl.armor_penetration * 100.0), false, true),
		0.75, fcol, ref.armor_penetration if ref else -1.0, "%.0f%%" % (ref.armor_penetration * 100.0) if ref else ""
	)
	_add_metric_row(
		war_box, "Tracking ECCM",
		NavalIntelDBRef.resolve_metric(mid, tier, "tracking_eccm", msl.tracking_eccm, "%.0f%%" % (msl.tracking_eccm * 100.0), false, true),
		1.0, fcol, ref.tracking_eccm if ref else -1.0, "%.0f%%" % (ref.tracking_eccm * 100.0) if ref else ""
	)
	_add_metric_row(
		war_box, "PD Evasion",
		NavalIntelDBRef.resolve_metric(mid, tier, "pd_evasion", msl.pd_evasion, "%.0f%%" % (msl.pd_evasion * 100.0), false, true),
		0.30, fcol, ref.pd_evasion if ref else -1.0, "%.0f%%" % (ref.pd_evasion * 100.0) if ref else ""
	)
