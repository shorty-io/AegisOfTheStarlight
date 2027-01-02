class_name SectorMapView
extends Control

const SectorMapDataScript = preload("res://scripts/resources/sector_map_data.gd")
const NavalIntelModalScript = preload("res://scripts/naval_intel_modal.gd")

signal closed
signal mission_launch_requested(mission_id: String)

const COLOR_BG: Color = Color(0.025, 0.042, 0.068, 0.98)
const COLOR_PANEL: Color = Color(0.045, 0.075, 0.115, 0.96)
const COLOR_EDGE: Color = Color(0.18, 0.34, 0.48, 0.90)
const COLOR_TEXT: Color = Color(0.88, 0.94, 0.98)
const COLOR_MUTED: Color = Color(0.54, 0.68, 0.78)
const COLOR_ACCENT: Color = Color(0.32, 0.84, 1.0)
const COLOR_GOLD: Color = Color(1.0, 0.82, 0.36)
const COLOR_ALERT: Color = Color(0.96, 0.36, 0.34)

var _sector_data: Resource
var _selected_system_id: String = "caledon"
var _active_mission_system_id: String = "caledon"
var _filter_faction_id: String = "ALL"
var _overlay_mode: bool = false

var _canvas: SectorMapCanvas
var _close_button: Button
var _campaign_status_label: Label
var _sys_title_label: Label
var _sys_faction_label: Label
var _sys_mission_banner: PanelContainer
var _sys_mission_label: Label
var _sys_mission_desc_label: Label
var _sys_launch_button: Button
var _sys_history_button: Button
var _selected_mission_id: String = ""
var _historical_missions: Array[Dictionary] = []
var _history_modal: Control
var _history_title_label: Label
var _history_subtitle_label: Label
var _history_list_box: VBoxContainer
var _sys_star_label: Label
var _sys_hyper_label: Label
var _sys_planets_box: VBoxContainer
var _sys_notes_label: Label
var _sys_links_box: VBoxContainer

var _fac_title_label: Label
var _fac_role_label: Label
var _fac_desc_label: Label
var _fac_stats_box: VBoxContainer
var _fac_intel_button: Button
var _selected_faction_id: String = "CSDF"
var _intel_modal: Control
var _filter_buttons: Dictionary = {}


class SectorMapCanvas extends Control:

	signal system_selected(system_id: String)

	var sector_data: Resource
	var selected_system_id: String = "caledon"
	var active_mission_system_id: String = "caledon"
	var hovered_system_id: String = ""
	var filter_faction_id: String = "ALL"

	var _zoom: float = 1.0
	var _pan: Vector2 = Vector2.ZERO
	var _dragging: bool = false
	var _drag_start: Vector2 = Vector2.ZERO
	var _pan_start: Vector2 = Vector2.ZERO
	var _pulse_time: float = 0.0
	var _bg_stars: Array[Dictionary] = []

	func _ready() -> void:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_STOP
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 4219
		for _i in range(110):
			_bg_stars.append({
				"pos": Vector2(rng.randf(), rng.randf()),
				"r": rng.randf_range(0.7, 1.8),
				"a": rng.randf_range(0.12, 0.48)
			})

	func _process(delta: float) -> void:
		_pulse_time += delta
		queue_redraw()

	func reset_view() -> void:
		_zoom = 1.0
		_pan = Vector2.ZERO
		queue_redraw()

	func _map_to_screen(norm_pos: Vector2) -> Vector2:
		var pad: Vector2 = Vector2(56.0, 48.0)
		var usable: Vector2 = Vector2(maxf(120.0, size.x - pad.x * 2.0), maxf(120.0, size.y - pad.y * 2.0))
		var base_pt: Vector2 = pad + Vector2(norm_pos.x * usable.x, norm_pos.y * usable.y)
		var center: Vector2 = size * 0.5
		return center + (base_pt - center) * _zoom + _pan

	func _find_system_at(screen_pos: Vector2) -> String:
		if sector_data == null:
			return ""
		var best_id: String = ""
		var best_dist: float = 28.0
		for sys in sector_data.systems:
			var pt: Vector2 = _map_to_screen(sys["map_pos"])
			var d: float = pt.distance_to(screen_pos)
			if d < best_dist:
				best_dist = d
				best_id = sys["id"]
		return best_id

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
				_zoom = clampf(_zoom * 1.12, 0.72, 2.5)
				queue_redraw()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
				_zoom = clampf(_zoom / 1.12, 0.72, 2.5)
				queue_redraw()
			elif mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					var hit: String = _find_system_at(mb.position)
					if not hit.is_empty():
						selected_system_id = hit
						system_selected.emit(hit)
						queue_redraw()
					else:
						_dragging = true
						_drag_start = mb.position
						_pan_start = _pan
				else:
					_dragging = false
			elif mb.button_index == MOUSE_BUTTON_MIDDLE or mb.button_index == MOUSE_BUTTON_RIGHT:
				if mb.pressed:
					_dragging = true
					_drag_start = mb.position
					_pan_start = _pan
				else:
					_dragging = false
		elif event is InputEventMouseMotion:
			var mm: InputEventMouseMotion = event
			if _dragging:
				_pan = _pan_start + (mm.position - _drag_start)
				queue_redraw()
			else:
				var h: String = _find_system_at(mm.position)
				if h != hovered_system_id:
					hovered_system_id = h
					queue_redraw()

	func _draw_dashed_line(a: Vector2, b: Vector2, col: Color, width: float, dash: float = 8.0, gap: float = 6.0) -> void:
		var delta_v: Vector2 = b - a
		var length: float = delta_v.length()
		if length <= 1.0:
			return
		var dir: Vector2 = delta_v / length
		var t: float = 0.0
		while t < length:
			var seg_end: float = minf(t + dash, length)
			draw_line(a + dir * t, a + dir * seg_end, col, width, true)
			t += dash + gap

	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		# Deep space background
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.018, 0.030, 0.052), true)

		# Subtle CIC tactical grid
		var grid_col: Color = Color(0.14, 0.28, 0.42, 0.14)
		var step: float = 64.0 * _zoom
		if step >= 18.0:
			var ox: float = fmod(size.x * 0.5 + _pan.x, step)
			var oy: float = fmod(size.y * 0.5 + _pan.y, step)
			var gx: float = ox
			while gx < size.x:
				draw_line(Vector2(gx, 0.0), Vector2(gx, size.y), grid_col, 1.0)
				gx += step
			var gy: float = oy
			while gy < size.y:
				draw_line(Vector2(0.0, gy), Vector2(size.x, gy), grid_col, 1.0)
				gy += step

		# Background starfield
		for st in _bg_stars:
			var sp: Vector2 = Vector2(st["pos"].x * size.x, st["pos"].y * size.y)
			draw_circle(sp, st["r"], Color(0.82, 0.90, 1.0, st["a"]))

		if sector_data == null:
			return

		var sys_pos: Dictionary = {}
		var sys_by_id: Dictionary = {}
		for sys in sector_data.systems:
			var sid: String = sys["id"]
			sys_pos[sid] = _map_to_screen(sys["map_pos"])
			sys_by_id[sid] = sys

		# Off-map Old Core / USFN Major Trunk indicator above Haven-7
		if sys_pos.has("haven_7"):
			var h_pt: Vector2 = sys_pos["haven_7"]
			var top_pt: Vector2 = h_pt + Vector2(0.0, -48.0 * _zoom)
			_draw_dashed_line(h_pt, top_pt, Color(0.96, 0.84, 0.42, 0.65), 2.0, 6.0, 5.0)
			draw_string(
				font,
				top_pt + Vector2(-95.0, -6.0),
				"▲ OLD CORE TRUNK (EARTH / SOL — USFN)",
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				10,
				Color(0.96, 0.84, 0.42, 0.85)
			)

		# 1. Soft faction territory halos behind star nodes
		for sys in sector_data.systems:
			var sid: String = sys["id"]
			var fid: String = sys["faction_id"]
			var f_res: Resource = sector_data.factions.get(fid, null)
			var f_col: Color = f_res.color if f_res != null else Color(0.5, 0.7, 0.9)
			var dimmed: bool = (filter_faction_id != "ALL" and fid != filter_faction_id)
			var alpha_mul: float = 0.22 if dimmed else 1.0
			var pt: Vector2 = sys_pos[sid]
			var base_r: float = (44.0 if sys.get("is_capital", false) else 32.0) * _zoom
			draw_circle(pt, base_r, Color(f_col.r, f_col.g, f_col.b, 0.08 * alpha_mul))
			draw_circle(pt, base_r * 0.62, Color(f_col.r, f_col.g, f_col.b, 0.11 * alpha_mul))

		# 2. Hyper-Junction Lanes
		for lane in sector_data.hyper_lanes:
			var a_id: String = lane.get("from", "")
			var b_id: String = lane.get("to", "")
			if not sys_pos.has(a_id) or not sys_pos.has(b_id):
				continue
			var pa: Vector2 = sys_pos[a_id]
			var pb: Vector2 = sys_pos[b_id]
			var ltype: String = lane.get("type", "STANDARD")
			var touches_sel: bool = (a_id == selected_system_id or b_id == selected_system_id)
			var touches_hov: bool = (a_id == hovered_system_id or b_id == hovered_system_id)
			var hi: bool = touches_sel or touches_hov

			var lcol: Color = Color(0.36, 0.56, 0.74, 0.50)
			var lwidth: float = 1.6
			if ltype == "TRUNK":
				lcol = Color(0.56, 0.86, 1.0, 0.68)
				lwidth = 2.6
			elif ltype == "CONTESTED":
				lcol = Color(0.96, 0.44, 0.34, 0.65)
				lwidth = 2.0
			elif ltype == "SMUGGLER":
				lcol = Color(0.86, 0.54, 0.94, 0.58)
				lwidth = 1.8

			if hi:
				lcol = Color(lcol.r, lcol.g, lcol.b, 0.95).lightened(0.22)
				lwidth += 1.2

			if ltype == "SMUGGLER" or ltype == "CONTESTED":
				_draw_dashed_line(pa, pb, lcol, lwidth, 8.0, 5.0)
			else:
				draw_line(pa, pb, lcol, lwidth, true)

			if hi and not lane.get("label", "").is_empty():
				var mid: Vector2 = (pa + pb) * 0.5
				draw_string(
					font,
					mid + Vector2(6.0, -4.0),
					lane["label"],
					HORIZONTAL_ALIGNMENT_LEFT,
					-1,
					9,
					Color(0.86, 0.94, 1.0, 0.85)
				)

		# 3. Star System Nodes & Labels
		var pulse: float = 0.5 + 0.5 * sin(_pulse_time * 3.8)
		for sys in sector_data.systems:
			var sid: String = sys["id"]
			var fid: String = sys["faction_id"]
			var f_res: Resource = sector_data.factions.get(fid, null)
			var f_col: Color = f_res.color if f_res != null else Color(0.6, 0.8, 1.0)
			var s_col: Color = sys.get("star_color", Color.WHITE)
			var pt: Vector2 = sys_pos[sid]
			var is_sel: bool = (sid == selected_system_id)
			var is_hov: bool = (sid == hovered_system_id)
			var is_cap: bool = sys.get("is_capital", false)
			var is_active_mission: bool = (sid == active_mission_system_id)
			var dimmed: bool = (filter_faction_id != "ALL" and fid != filter_faction_id and not is_sel)
			var a_mul: float = 0.32 if dimmed else 1.0

			# Active mission pulsing tactical reticle
			if is_active_mission:
				var m_r: float = (18.0 + 4.5 * pulse) * _zoom
				draw_arc(pt, m_r, 0.0, TAU, 36, Color(0.32, 0.94, 0.72, 0.55 + 0.35 * pulse), 1.8, true)

			# Selection bracket ring
			if is_sel or is_hov:
				var sel_r: float = (16.5 if is_sel else 14.0) * _zoom
				var sel_col: Color = Color(1.0, 0.92, 0.45, 0.95) if is_sel else Color(0.85, 0.95, 1.0, 0.75)
				draw_arc(pt, sel_r, 0.0, TAU, 32, sel_col, 2.0 if is_sel else 1.4, true)

			# Faction sovereignty ring
			var ring_r: float = (11.5 if is_cap else 8.8) * _zoom
			draw_arc(pt, ring_r, 0.0, TAU, 28, Color(f_col.r, f_col.g, f_col.b, 0.90 * a_mul), 2.0 if is_cap else 1.5, true)
			if is_cap:
				draw_arc(pt, ring_r + 3.2 * _zoom, 0.0, TAU, 28, Color(f_col.r, f_col.g, f_col.b, 0.45 * a_mul), 1.1, true)

			# Spectral Star Core (binary twin-star rendering for Kagura!)
			var core_r: float = (5.4 if is_cap else 4.3) * _zoom
			if sys.has("binary_color"):
				var b_col: Color = sys["binary_color"]
				draw_circle(pt + Vector2(-2.4 * _zoom, -1.0 * _zoom), core_r * 0.82, Color(s_col.r, s_col.g, s_col.b, a_mul))
				draw_circle(pt + Vector2(2.8 * _zoom, 1.4 * _zoom), core_r * 0.64, Color(b_col.r, b_col.g, b_col.b, a_mul))
			else:
				draw_circle(pt, core_r, Color(s_col.r, s_col.g, s_col.b, a_mul))
				draw_circle(pt, core_r * 0.48, Color(1.0, 1.0, 1.0, 0.92 * a_mul))

			# System name & faction tag
			var label_y: float = ring_r + 14.0
			var title_txt: String = sys["name"].to_upper() if is_cap else sys["name"]
			var title_col: Color = Color(1.0, 0.96, 0.76, a_mul) if is_sel else Color(0.90, 0.95, 1.0, a_mul)
			draw_string(
				font,
				pt + Vector2(-36.0, label_y),
				title_txt,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				11 if is_cap or is_sel else 10,
				title_col
			)
			var prefix: String = f_res.navy_prefix if f_res != null else fid
			var tag_txt: String = "[%s]  %.1f lm" % [prefix, float(sys.get("hyper_limit_lm", 10.0))]
			draw_string(
				font,
				pt + Vector2(-36.0, label_y + 12.0),
				tag_txt,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				9,
				Color(f_col.r, f_col.g, f_col.b, 0.85 * a_mul)
			)

			if is_active_mission:
				draw_string(
					font,
					pt + Vector2(-36.0, -ring_r - 7.0),
					"★ TG 14.2",
					HORIZONTAL_ALIGNMENT_LEFT,
					-1,
					9,
					Color(0.32, 0.96, 0.72, 0.95)
				)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sector_data = SectorMapDataScript.create_default_sector()
	_build_ui()
	refresh_from_campaign(true)


func _get_campaign() -> Node:
	return get_node_or_null("/root/CampaignState")


func refresh_from_campaign(auto_select_active: bool = false) -> void:
	var camp: Node = _get_campaign()
	if camp != null:
		camp.apply_modifiers_to_factions(_sector_data.factions)
		_active_mission_system_id = camp.get_active_mission_system_id()
		if _canvas != null:
			_canvas.active_mission_system_id = _active_mission_system_id
			_canvas.queue_redraw()
		if is_instance_valid(_campaign_status_label):
			var branch_txt: String = "ACT I  ·  OPERATION READY"
			if camp.is_mission_completed("mission_01"):
				branch_txt = (
					"BRANCH A: UNMASKED (VAELOR INTEL +10%% EW)  ·  NEXT: OPERATION STARFALL"
					if camp.m01_intel_captured
					else "BRANCH B: BLIND SPOT (RAIDERS UNIDENTIFIED)  ·  NEXT: GHOST TRAIL"
				)
			_campaign_status_label.text = branch_txt
		if auto_select_active:
			_selected_system_id = _active_mission_system_id
	_select_system(_selected_system_id)


func set_overlay_mode(is_overlay: bool) -> void:
	_overlay_mode = is_overlay
	if is_instance_valid(_close_button):
		_close_button.visible = _overlay_mode


func set_active_mission_system(system_id: String) -> void:
	_active_mission_system_id = system_id
	if _canvas != null:
		_canvas.active_mission_system_id = system_id
		_canvas.queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	if is_instance_valid(_history_modal) and _history_modal.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			_close_history_modal()
			get_viewport().set_input_as_handled()
		return
	if not _overlay_mode:
		return
	if is_instance_valid(_intel_modal) and _intel_modal.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		closed.emit()
		get_viewport().set_input_as_handled()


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
	var bg: ColorRect = ColorRect.new()
	bg.color = COLOR_BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var root_col: VBoxContainer = VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 8)
	margin.add_child(root_col)

	# --- HEADER ---
	var header: PanelContainer = PanelContainer.new()
	header.add_theme_stylebox_override("panel", _make_style(COLOR_PANEL, COLOR_EDGE, 6, 8))
	root_col.add_child(header)

	var hrow: HBoxContainer = HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 12)
	header.add_child(hrow)

	var camp_h: Node = _get_campaign()
	var cmdr_h = camp_h.get_commander() if (camp_h != null and camp_h.has_method("get_commander")) else null
	if cmdr_h != null:
		var pframe: PanelContainer = PanelContainer.new()
		pframe.custom_minimum_size = Vector2(44.0, 44.0)
		pframe.add_theme_stylebox_override("panel", _make_style(Color(0.015, 0.03, 0.05), cmdr_h.get_style_accent(), 5, 2))
		pframe.tooltip_text = "%s (%s)\n%s  ·  %s" % [
			cmdr_h.get_full_title(),
			cmdr_h.get_pronouns_label(),
			cmdr_h.get_style_title(),
			cmdr_h.get_style_perk_short()
		]
		var ptex: TextureRect = TextureRect.new()
		ptex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ptex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		ptex.custom_minimum_size = Vector2(38.0, 38.0)
		ptex.texture = cmdr_h.load_portrait_texture()
		pframe.add_child(ptex)
		hrow.add_child(pframe)

	var title_box: VBoxContainer = VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	var cmdr_hdr_suffix: String = ("  ·  %s (%s)" % [cmdr_h.get_short_title(), cmdr_h.get_style_title()]) if cmdr_h != null else ""
	title_box.add_child(_make_label("STRATEGIC SECTOR ATLAS  /  CAMPAIGN COMMAND HUB" + cmdr_hdr_suffix, 14, COLOR_TEXT))
	_campaign_status_label = _make_label("17 STAR SYSTEMS  ·  8 FACTIONS  ·  HYPER-JUNCTION NETWORK  (DRAG TO PAN · SCROLL TO ZOOM)", 10, COLOR_MUTED)
	title_box.add_child(_campaign_status_label)
	hrow.add_child(title_box)

	var reset_camp_btn: Button = _make_button("NEW CAMPAIGN", COLOR_ALERT)
	reset_camp_btn.custom_minimum_size = Vector2(116.0, 32.0)
	reset_camp_btn.tooltip_text = "Return to Officer Dossier to start a new campaign with a new Commander."
	reset_camp_btn.pressed.connect(
		func() -> void:
			var camp: Node = _get_campaign()
			if camp != null:
				camp.reset_campaign(false)
			if not _overlay_mode:
				get_tree().change_scene_to_file("res://scenes/title_screen.tscn")
			else:
				refresh_from_campaign(true)
	)
	hrow.add_child(reset_camp_btn)

	var intel_btn: Button = _make_button("RNI INTEL DATABASE", COLOR_ACCENT)
	intel_btn.custom_minimum_size = Vector2(150.0, 32.0)
	intel_btn.tooltip_text = "Open the RNI Naval Intelligence Compendium (Faction Ships & Weapons)."
	intel_btn.pressed.connect(func() -> void: _open_intel_database("ALL"))
	hrow.add_child(intel_btn)

	var reset_btn: Button = _make_button("RESET VIEW", COLOR_ACCENT)
	reset_btn.custom_minimum_size = Vector2(98.0, 32.0)
	reset_btn.pressed.connect(func() -> void: _canvas.reset_view())
	hrow.add_child(reset_btn)

	_close_button = _make_button("RETURN TO BRIDGE (ESC)", COLOR_GOLD)
	_close_button.custom_minimum_size = Vector2(168.0, 32.0)
	_close_button.visible = _overlay_mode
	_close_button.pressed.connect(func() -> void: closed.emit())
	hrow.add_child(_close_button)

	# --- MAIN BODY (MAP CANVAS + RIGHT DOSSIER) ---
	var body: HBoxContainer = HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_col.add_child(body)

	var map_panel: PanelContainer = PanelContainer.new()
	map_panel.add_theme_stylebox_override("panel", _make_style(Color(0.02, 0.035, 0.06), COLOR_EDGE, 6, 4))
	map_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(map_panel)

	_canvas = SectorMapCanvas.new()
	_canvas.sector_data = _sector_data
	_canvas.selected_system_id = _selected_system_id
	_canvas.active_mission_system_id = _active_mission_system_id
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.system_selected.connect(_select_system)
	map_panel.add_child(_canvas)

	# --- RIGHT DOSSIER PANEL ---
	var dossier_panel: PanelContainer = PanelContainer.new()
	dossier_panel.custom_minimum_size.x = 390.0
	dossier_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dossier_panel.add_theme_stylebox_override("panel", _make_style(COLOR_PANEL, COLOR_EDGE, 6, 10))
	body.add_child(dossier_panel)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dossier_panel.add_child(scroll)

	var dcol: VBoxContainer = VBoxContainer.new()
	dcol.add_theme_constant_override("separation", 7)
	dcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(dcol)

	dcol.add_child(_make_label("STAR SYSTEM DOSSIER", 10, COLOR_MUTED))
	_sys_title_label = _make_label("", 17, COLOR_TEXT)
	dcol.add_child(_sys_title_label)
	_sys_faction_label = _make_label("", 11, COLOR_ACCENT)
	dcol.add_child(_sys_faction_label)

	_sys_mission_banner = PanelContainer.new()
	_sys_mission_banner.visible = false
	var mbox: VBoxContainer = VBoxContainer.new()
	mbox.add_theme_constant_override("separation", 5)
	_sys_mission_label = _make_label("", 11, COLOR_GOLD, true)
	mbox.add_child(_sys_mission_label)
	_sys_mission_desc_label = _make_label("", 10, COLOR_TEXT, true)
	_sys_mission_desc_label.visible = false
	mbox.add_child(_sys_mission_desc_label)
	_sys_launch_button = _make_button("LAUNCH MISSION", Color(0.32, 0.94, 0.72))
	_sys_launch_button.visible = false
	_sys_launch_button.pressed.connect(_on_launch_mission_pressed)
	mbox.add_child(_sys_launch_button)
	_sys_history_button = _make_button("HISTORICAL MISSIONS →", COLOR_GOLD)
	_sys_history_button.visible = false
	_sys_history_button.tooltip_text = "Open older missions and story events in this star system for replay."
	_sys_history_button.pressed.connect(_open_history_modal)
	mbox.add_child(_sys_history_button)
	_sys_mission_banner.add_child(mbox)
	dcol.add_child(_sys_mission_banner)

	dcol.add_child(HSeparator.new())
	dcol.add_child(_make_label("ASTRONOMICAL PROFILE", 10, COLOR_MUTED))
	_sys_star_label = _make_label("", 11, COLOR_TEXT, true)
	dcol.add_child(_sys_star_label)
	_sys_hyper_label = _make_label("", 11, COLOR_GOLD, true)
	dcol.add_child(_sys_hyper_label)

	dcol.add_child(HSeparator.new())
	dcol.add_child(_make_label("PLANETARY ARCHITECTURE & INSTALLATIONS", 10, COLOR_MUTED))
	_sys_planets_box = VBoxContainer.new()
	_sys_planets_box.add_theme_constant_override("separation", 4)
	dcol.add_child(_sys_planets_box)

	dcol.add_child(HSeparator.new())
	dcol.add_child(_make_label("TACTICAL & SENSOR NOTES", 10, COLOR_MUTED))
	_sys_notes_label = _make_label("", 11, COLOR_MUTED, true)
	dcol.add_child(_sys_notes_label)

	dcol.add_child(HSeparator.new())
	dcol.add_child(_make_label("CONNECTED HYPER-JUNCTIONS (CLICK TO JUMP)", 10, COLOR_MUTED))
	_sys_links_box = VBoxContainer.new()
	_sys_links_box.add_theme_constant_override("separation", 4)
	dcol.add_child(_sys_links_box)

	dcol.add_child(HSeparator.new())
	dcol.add_child(_make_label("CONTROLLING FACTION — STRATEGIC MATRIX", 10, COLOR_MUTED))
	_fac_title_label = _make_label("", 14, COLOR_TEXT)
	dcol.add_child(_fac_title_label)
	_fac_role_label = _make_label("", 10, COLOR_ACCENT, true)
	dcol.add_child(_fac_role_label)
	_fac_desc_label = _make_label("", 10, COLOR_MUTED, true)
	dcol.add_child(_fac_desc_label)
	_fac_stats_box = VBoxContainer.new()
	_fac_stats_box.add_theme_constant_override("separation", 5)
	dcol.add_child(_fac_stats_box)

	_fac_intel_button = _make_button("FLEET & ORDNANCE INTEL →", COLOR_ACCENT)
	_fac_intel_button.pressed.connect(func() -> void: _open_intel_database(_selected_faction_id))
	dcol.add_child(_fac_intel_button)

	# --- BOTTOM FACTION FILTER / LEGEND BAR ---
	var footer: PanelContainer = PanelContainer.new()
	footer.add_theme_stylebox_override("panel", _make_style(COLOR_PANEL, COLOR_EDGE, 6, 6))
	root_col.add_child(footer)

	var frow: HBoxContainer = HBoxContainer.new()
	frow.add_theme_constant_override("separation", 6)
	footer.add_child(frow)
	frow.add_child(_make_label("FILTER FACTION:", 10, COLOR_MUTED))

	var all_btn: Button = _make_button("ALL (16)", COLOR_ACCENT)
	all_btn.pressed.connect(_set_faction_filter.bind("ALL"))
	frow.add_child(all_btn)
	_filter_buttons["ALL"] = all_btn

	for fid in ["RANS", "VHN", "CSDF", "KSDF", "USFN", "TDF", "ASHARI"]:
		var f_res: Resource = _sector_data.factions.get(fid, null)
		if f_res == null:
			continue
		var fb: Button = _make_button("%s (%s)" % [f_res.navy_prefix, f_res.display_name.split(" ")[0]], f_res.color)
		fb.pressed.connect(_set_faction_filter.bind(fid))
		frow.add_child(fb)
		_filter_buttons[fid] = fb

	_refresh_filter_buttons()

	_intel_modal = NavalIntelModalScript.new()
	_intel_modal.visible = false
	add_child(_intel_modal)

	_build_history_modal()


func _open_intel_database(faction_id: String = "ALL") -> void:
	if is_instance_valid(_intel_modal):
		_intel_modal.open_for_faction(faction_id, "ships")


func _set_faction_filter(fid: String) -> void:
	_filter_faction_id = fid
	if _canvas != null:
		_canvas.filter_faction_id = fid
		_canvas.queue_redraw()
	_refresh_filter_buttons()
	if fid != "ALL":
		for sys in _sector_data.systems:
			if sys["faction_id"] == fid and sys.get("is_capital", false):
				_select_system(sys["id"])
				return
		for sys in _sector_data.systems:
			if sys["faction_id"] == fid:
				_select_system(sys["id"])
				return


func _refresh_filter_buttons() -> void:
	for fid in _filter_buttons:
		var btn: Button = _filter_buttons[fid]
		var active: bool = (fid == _filter_faction_id)
		var col: Color = COLOR_ACCENT
		if fid != "ALL" and _sector_data.factions.has(fid):
			col = _sector_data.factions[fid].color
		var fill: Color = Color(col.r * 0.25, col.g * 0.25, col.b * 0.25, 0.95) if active else Color(0.05, 0.085, 0.13)
		btn.add_theme_stylebox_override("normal", _make_style(fill, col if active else COLOR_EDGE, 5, 6))


func _select_system(system_id: String) -> void:
	var sys: Dictionary = _sector_data.get_system(system_id)
	if sys.is_empty():
		return
	_selected_system_id = system_id
	if _canvas != null:
		_canvas.selected_system_id = system_id
		_canvas.queue_redraw()

	var camp: Node = _get_campaign()
	var fid: String = sys.get("faction_id", "")
	var veridian_fallen: bool = (system_id == "veridian" and camp != null and bool(camp.get("veridian_event_seen")))
	var cinder_lib: bool = (system_id == "cinder" and camp != null and bool(camp.get("cinder_liberated")))
	var cinder_fallen: bool = (system_id == "cinder" and camp != null and bool(camp.get("cinder_event_seen")) and not cinder_lib)
	if veridian_fallen or cinder_fallen:
		fid = "VHN"
	var fac: Resource = _sector_data.factions.get(fid, null)
	var f_col: Color = fac.color if fac != null else COLOR_ACCENT

	_sys_title_label.text = sys["name"].to_upper()
	var status_str: String = sys.get("status_tag", "")
	if veridian_fallen:
		status_str = "VHN OCCUPIED — ARMISTICE LINE FALLEN"
	elif cinder_lib:
		status_str = "LIBERATED BY 1ST RMEF — OPERATION PHOENIX"
	elif cinder_fallen:
		status_str = "VHN OCCUPIED — PUPPET REGIME INSTALLED"
	_sys_faction_label.text = "%s  ·  %s" % [
		fac.display_name if fac != null else fid,
		status_str
	]
	_sys_faction_label.add_theme_color_override("font_color", f_col)

	var system_missions: Array[Dictionary] = []
	if camp != null and camp.has_method("get_missions_for_system"):
		system_missions = camp.get_missions_for_system(system_id)
	var camp_mission: Dictionary = (
		system_missions[0]
		if not system_missions.is_empty()
		else (camp.get_mission_for_system(system_id) if camp != null else {})
	)
	_historical_missions.clear()
	for i in range(1, system_missions.size()):
		_historical_missions.append(system_missions[i])

	var m_tag: String = sys.get("mission_tag", "")
	_selected_mission_id = ""
	if not camp_mission.is_empty():
		_selected_mission_id = camp_mission["id"]
		var is_done: bool = camp.is_mission_completed(_selected_mission_id)
		var is_active: bool = (system_id == _active_mission_system_id)
		var b_col: Color = Color(0.32, 0.94, 0.72) if is_active else COLOR_GOLD
		_sys_mission_banner.visible = true
		_sys_mission_banner.add_theme_stylebox_override("panel", _make_style(Color(b_col.r * 0.14, b_col.g * 0.14, b_col.b * 0.14), b_col, 5, 8))
		var is_alt: bool = bool(camp_mission.get("alternate", false))
		var status_suffix: String = "  [◇ ALTERNATE BRANCH]" if is_alt else ("  [✓ CLEARED]" if is_done else "  [★ ACTIVE OBJECTIVE]")
		_sys_mission_label.text = "%s%s\n%s" % [camp_mission["title"], status_suffix, camp_mission["branch_label"]]
		_sys_mission_label.add_theme_color_override("font_color", b_col)
		_sys_mission_desc_label.text = camp_mission["summary"]
		_sys_mission_desc_label.visible = true
		_sys_launch_button.visible = true
		var playable: bool = bool(camp_mission.get("playable", false))
		_sys_launch_button.disabled = not playable
		_sys_launch_button.text = _format_mission_action_label(camp_mission, is_done)
		if is_instance_valid(_sys_history_button):
			_sys_history_button.visible = not _historical_missions.is_empty()
			if not _historical_missions.is_empty():
				_sys_history_button.text = "HISTORICAL MISSIONS (%d) →" % _historical_missions.size()
	elif not m_tag.is_empty():
		var is_active: bool = (system_id == _active_mission_system_id)
		var b_col: Color = Color(0.32, 0.94, 0.72) if is_active else COLOR_GOLD
		_sys_mission_banner.visible = true
		_sys_mission_banner.add_theme_stylebox_override("panel", _make_style(Color(b_col.r * 0.12, b_col.g * 0.12, b_col.b * 0.12), b_col, 5, 6))
		_sys_mission_label.text = ("★ " if is_active else "◆ ") + m_tag
		_sys_mission_label.add_theme_color_override("font_color", b_col)
		_sys_mission_desc_label.visible = false
		_sys_launch_button.visible = false
		if is_instance_valid(_sys_history_button):
			_sys_history_button.visible = false
	else:
		_sys_mission_banner.visible = false
		_sys_mission_desc_label.visible = false
		_sys_launch_button.visible = false
		if is_instance_valid(_sys_history_button):
			_sys_history_button.visible = false

	_sys_star_label.text = "Primary Star: %s — %s" % [sys.get("star_name", ""), sys.get("spectral_class", "")]
	_sys_hyper_label.text = "Hyper-Limit Radius: %.1f light-minutes  (%.2f AU)" % [
		float(sys.get("hyper_limit_lm", 0.0)),
		float(sys.get("hyper_limit_au", 0.0))
	]

	for c in _sys_planets_box.get_children():
		c.queue_free()
	for p_txt in sys.get("planets", []):
		_sys_planets_box.add_child(_make_label("• " + p_txt, 10, COLOR_TEXT, true))

	_sys_notes_label.text = sys.get("tactical_notes", "")

	for c in _sys_links_box.get_children():
		c.queue_free()
	var neighbors: Array[Dictionary] = _sector_data.get_neighbors(system_id)
	for nb in neighbors:
		var nsys: Dictionary = nb["system"]
		var nfac: Resource = _sector_data.factions.get(nsys["faction_id"], null)
		var ncol: Color = nfac.color if nfac != null else COLOR_ACCENT
		var nprefix: String = nfac.navy_prefix if nfac != null else nsys["faction_id"]
		var btn: Button = _make_button(
			"→ %s  [%s]   ·   %s" % [nsys["name"], nprefix, nb["lane_label"]],
			ncol
		)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(_select_system.bind(nsys["id"]))
		_sys_links_box.add_child(btn)

	# Controlling Faction Strategic Stats (6 core stats from GDD §4.2 & §4.4)
	_selected_faction_id = fid
	if is_instance_valid(_fac_intel_button):
		var fac_tag: String = fac.navy_prefix if fac != null else fid
		_fac_intel_button.text = "VIEW %s SHIPS & ORDNANCE INTEL →" % fac_tag
		_fac_intel_button.add_theme_stylebox_override("normal", _make_style(Color(f_col.r * 0.14, f_col.g * 0.14, f_col.b * 0.14), f_col, 5, 6))
	for c in _fac_stats_box.get_children():
		c.queue_free()
	if fac != null:
		_fac_title_label.text = "%s (%s)" % [fac.display_name, fac.navy_prefix]
		_fac_title_label.add_theme_color_override("font_color", f_col)
		_fac_role_label.text = fac.alignment_role
		_fac_desc_label.text = fac.description

		var stat_rows: Array[Array] = [
			["industry", "Industrial Capacity"],
			["economy", "Economic Output"],
			["rd_tier", "Military R&D Tier"],
			["sensor_ew", "Sensor & EW Doctrine"],
			["crew_quality", "Naval Crew Quality"],
			["political_will", "Political Will"]
		]
		for row_spec in stat_rows:
			var key: String = row_spec[0]
			var lbl: String = row_spec[1]
			var val: int = fac.get_effective_stat(key)
			var mod: int = fac.get_stat_modifier(key)

			var rbox: HBoxContainer = HBoxContainer.new()
			rbox.add_theme_constant_override("separation", 8)
			var name_l: Label = _make_label(lbl, 10, COLOR_TEXT)
			name_l.custom_minimum_size.x = 136.0
			rbox.add_child(name_l)

			var bar: ProgressBar = ProgressBar.new()
			bar.min_value = 0.0
			bar.max_value = 10.0
			bar.value = float(val)
			bar.show_percentage = false
			bar.custom_minimum_size = Vector2(120.0, 14.0)
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var bg_sb: StyleBoxFlat = StyleBoxFlat.new()
			bg_sb.bg_color = Color(0.03, 0.05, 0.08)
			bg_sb.set_corner_radius_all(3)
			var fill_sb: StyleBoxFlat = StyleBoxFlat.new()
			fill_sb.bg_color = f_col
			fill_sb.set_corner_radius_all(3)
			bar.add_theme_stylebox_override("background", bg_sb)
			bar.add_theme_stylebox_override("fill", fill_sb)
			rbox.add_child(bar)

			var mod_str: String = "" if mod == 0 else (" (%+d)" % mod)
			var val_col: Color = Color(0.32, 0.96, 0.68) if mod > 0 else (COLOR_ALERT if mod < 0 else f_col)
			var val_l: Label = _make_label("%d/10%s" % [val, mod_str], 10, val_col)
			val_l.custom_minimum_size.x = 58.0
			val_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			rbox.add_child(val_l)

			_fac_stats_box.add_child(rbox)


func _format_mission_action_label(mdef: Dictionary, is_done: bool) -> String:
	var playable: bool = bool(mdef.get("playable", false))
	var is_story: bool = bool(mdef.get("is_story_event", false))
	var short_title: String = str(mdef.get("title", "MISSION")).split(":")[0]
	if playable and is_story:
		return "REPLAY STORY EVENT"
	if playable and is_done:
		return "REPLAY " + short_title
	if playable:
		return "LAUNCH " + short_title
	return "UNLOCKED — NEXT IN DEVELOPMENT"


func _build_history_modal() -> void:
	_history_modal = Control.new()
	_history_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_history_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_history_modal.visible = false
	add_child(_history_modal)

	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color(0.012, 0.022, 0.038, 0.88)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.gui_input.connect(
		func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				_close_history_modal()
	)
	_history_modal.add_child(backdrop)

	var frame: PanelContainer = PanelContainer.new()
	frame.anchor_left = 0.18
	frame.anchor_top = 0.14
	frame.anchor_right = 0.82
	frame.anchor_bottom = 0.86
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	frame.add_theme_stylebox_override("panel", _make_style(COLOR_PANEL, COLOR_GOLD, 8, 14))
	_history_modal.add_child(frame)

	var root_col: VBoxContainer = VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 10)
	frame.add_child(root_col)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	root_col.add_child(header)

	var title_box: VBoxContainer = VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	_history_title_label = _make_label("HISTORICAL MISSIONS", 15, COLOR_TEXT)
	title_box.add_child(_history_title_label)
	_history_subtitle_label = _make_label("SELECT ANY PRIOR OPERATION OR STORY PLAYBACK IN THIS SYSTEM TO REPLAY", 10, COLOR_MUTED)
	title_box.add_child(_history_subtitle_label)
	header.add_child(title_box)

	var close_btn: Button = _make_button("CLOSE (ESC)", COLOR_GOLD)
	close_btn.custom_minimum_size = Vector2(116.0, 30.0)
	close_btn.pressed.connect(_close_history_modal)
	header.add_child(close_btn)

	root_col.add_child(HSeparator.new())

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_col.add_child(scroll)

	_history_list_box = VBoxContainer.new()
	_history_list_box.add_theme_constant_override("separation", 10)
	_history_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_history_list_box)


func _open_history_modal() -> void:
	if _historical_missions.is_empty() or not is_instance_valid(_history_modal):
		return
	var camp: Node = _get_campaign()
	var sys: Dictionary = _sector_data.get_system(_selected_system_id) if _sector_data != null else {}
	var sys_name: String = str(sys.get("name", _selected_system_id)).to_upper()
	_history_title_label.text = "%s — HISTORICAL MISSIONS (%d)" % [sys_name, _historical_missions.size()]
	_history_subtitle_label.text = "PRIOR OPERATIONS & STORY PLAYBACKS ARCHIVED FOR %s" % sys_name

	for c in _history_list_box.get_children():
		c.queue_free()

	for mdef in _historical_missions:
		var mid: String = str(mdef.get("id", ""))
		var is_done: bool = camp != null and camp.is_mission_completed(mid)
		var is_alt: bool = bool(mdef.get("alternate", false))
		var is_story: bool = bool(mdef.get("is_story_event", false))
		var playable: bool = bool(mdef.get("playable", false))
		var accent: Color = COLOR_ACCENT if is_story else COLOR_GOLD

		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_style(Color(0.030, 0.052, 0.084, 0.96), accent, 6, 10))
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var card_col: VBoxContainer = VBoxContainer.new()
		card_col.add_theme_constant_override("separation", 6)
		card.add_child(card_col)

		var top_row: HBoxContainer = HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 10)
		card_col.add_child(top_row)

		var meta_col: VBoxContainer = VBoxContainer.new()
		meta_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		meta_col.add_theme_constant_override("separation", 2)

		var status_suffix: String = (
			"  [◇ ALTERNATE BRANCH]" if is_alt
			else ("  [◈ STORY PLAYBACK]" if is_story else ("  [✓ CLEARED]" if is_done else "  [★ UNLOCKED]"))
		)
		meta_col.add_child(_make_label(str(mdef.get("title", mid)) + status_suffix, 12, accent, true))
		meta_col.add_child(_make_label(str(mdef.get("branch_label", "")), 10, COLOR_MUTED, true))

		if is_done and camp != null and camp.completed_missions.has(mid):
			var rec: Dictionary = camp.completed_missions.get(mid, {})
			var outcome_str: String = str(rec.get("outcome", "")).replace("_", " ")
			if not outcome_str.is_empty():
				meta_col.add_child(_make_label("RECORDED OUTCOME: " + outcome_str, 10, Color(0.32, 0.94, 0.72)))

		top_row.add_child(meta_col)

		var launch_btn: Button = _make_button(_format_mission_action_label(mdef, is_done), Color(0.32, 0.94, 0.72) if playable else COLOR_EDGE)
		launch_btn.custom_minimum_size = Vector2(168.0, 32.0)
		launch_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		launch_btn.disabled = not playable
		launch_btn.pressed.connect(_on_historical_mission_launch.bind(mid))
		top_row.add_child(launch_btn)

		card_col.add_child(_make_label(str(mdef.get("summary", "")), 10, COLOR_TEXT, true))
		_history_list_box.add_child(card)

	_history_modal.visible = true
	_history_modal.move_to_front()


func _close_history_modal() -> void:
	if is_instance_valid(_history_modal):
		_history_modal.visible = false


func _on_historical_mission_launch(mission_id: String) -> void:
	_close_history_modal()
	_launch_mission(mission_id)


func _on_launch_mission_pressed() -> void:
	_launch_mission(_selected_mission_id)


func _launch_mission(mission_id: String) -> void:
	if mission_id.is_empty():
		return
	var camp: Node = _get_campaign()
	if camp == null:
		return
	var mdef: Dictionary = camp.get_mission_definition(mission_id)
	if not bool(mdef.get("playable", false)):
		return
	if not bool(mdef.get("is_story_event", false)):
		camp.active_mission_id = mission_id
	if _overlay_mode:
		mission_launch_requested.emit(mission_id)
	else:
		var spath: String = str(mdef.get("scene_path", ""))
		if not spath.is_empty():
			get_tree().change_scene_to_file(spath)
