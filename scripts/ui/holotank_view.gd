class_name HolotankView
extends Control

# Standalone 2D Tactical Holotank & Star-System Map renderer extracted from bridge_ui.gd.

const BridgeThemeRef = preload("res://scripts/ui/bridge_theme.gd")
const COLOR_PANEL_EDGE: Color = BridgeThemeRef.COLOR_PANEL_EDGE
const COLOR_TEXT: Color = BridgeThemeRef.COLOR_TEXT
const COLOR_MUTED: Color = BridgeThemeRef.COLOR_MUTED
const COLOR_FRIENDLY: Color = BridgeThemeRef.COLOR_FRIENDLY
const COLOR_GHOST: Color = BridgeThemeRef.COLOR_GHOST
const COLOR_ENEMY: Color = BridgeThemeRef.COLOR_ENEMY
const COLOR_PREDICTION: Color = BridgeThemeRef.COLOR_PREDICTION
const COLOR_ALERT: Color = BridgeThemeRef.COLOR_ALERT

signal contact_clicked(contact_id: String)
signal intercept_option_clicked(course: int)
signal waypoint_plotted(target_lm: Vector2)

var _picture: Dictionary = {}
var _selected_contact_id: String = ""
var _focused_tf_id: String = ""
var _show_intercept_preview: bool = false
var _highlighted_intercept_id: String = ""
var _hover_pos: Vector2 = Vector2(-1.0, -1.0)
var _hover_active: bool = false
var _dragging_waypoint: bool = false
var _hover_targets: Array[Dictionary] = []
var _red_alert_blend: float = 0.0
var _sweep_phase: float = 0.0
var _hit_flash: float = 0.0
var _system_map_mode: bool = false
var _zoom_factor: float = 1.0
var _pan_offset: Vector2 = Vector2.ZERO
var _dragging_pan: bool = false
var _drag_start_pos: Vector2 = Vector2.ZERO
var _drag_moved: bool = false
signal map_mode_changed(is_system_map: bool)


func set_system_map_mode(enabled: bool) -> void:
	if _system_map_mode == enabled:
		return
	_system_map_mode = enabled
	_zoom_factor = 1.0
	map_mode_changed.emit(_system_map_mode)
	queue_redraw()


func is_system_map_mode() -> bool:
	return _system_map_mode


func set_bridge_fx_state(red_alert_blend: float, sweep_phase: float, hit_flash: float) -> void:
	_red_alert_blend = red_alert_blend
	_sweep_phase = sweep_phase
	_hit_flash = hit_flash
	queue_redraw()


func set_selected_contact(contact_id: String) -> void:
	_selected_contact_id = contact_id
	queue_redraw()


func set_focused_tf(tf_id: String) -> void:
	_focused_tf_id = tf_id
	queue_redraw()


func set_tactical_picture(picture: Dictionary) -> void:
	_picture = picture
	queue_redraw()


func set_intercept_preview(show_preview: bool, highlighted_id: String = "") -> void:
	_show_intercept_preview = show_preview
	_highlighted_intercept_id = highlighted_id
	queue_redraw()


func _get_tactical_center() -> Vector2:
	return Vector2(size.x * 0.30, size.y * 0.54) + _pan_offset


func _screen_to_lm(screen_pos: Vector2) -> Vector2:
	var center: Vector2 = _get_tactical_center()
	var light_minute_scale: float = minf(size.x * 0.052, size.y * 0.13) * _zoom_factor
	if light_minute_scale <= 1.0e-4:
		return Vector2.ZERO
	var diff: Vector2 = (screen_pos - center) / light_minute_scale
	return Vector2(diff.x, -diff.y)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover_pos = event.position
		_hover_active = true
		if _dragging_pan and not _system_map_mode:
			if _drag_moved or (event.position - _drag_start_pos).length() > 5.0:
				_drag_moved = true
				_pan_offset += event.relative
		queue_redraw()
	elif (
		event is InputEventMouseButton
		and event.pressed
		and event.button_index == MOUSE_BUTTON_WHEEL_DOWN
	):
		if not _system_map_mode:
			_zoom_factor = maxf(0.55, _zoom_factor * 0.88)
			if _zoom_factor <= 0.60:
				set_system_map_mode(true)
			else:
				queue_redraw()
	elif (
		event is InputEventMouseButton
		and event.pressed
		and event.button_index == MOUSE_BUTTON_WHEEL_UP
	):
		if _system_map_mode:
			set_system_map_mode(false)
		else:
			_zoom_factor = minf(4.5, _zoom_factor * 1.18)
			queue_redraw()
	elif (
		event is InputEventMouseButton
		and event.button_index == MOUSE_BUTTON_MIDDLE
		and event.pressed
	):
		_pan_offset = Vector2.ZERO
		queue_redraw()
	elif (
		event is InputEventMouseButton
		and event.button_index == MOUSE_BUTTON_RIGHT
		and event.pressed
		and not _system_map_mode
	):
		waypoint_plotted.emit(_screen_to_lm(event.position))
		queue_redraw()
	elif (
		event is InputEventMouseButton
		and event.button_index == MOUSE_BUTTON_LEFT
	):
		if event.pressed:
			if event.double_click:
				_pan_offset = Vector2.ZERO
				_dragging_pan = false
				_drag_moved = false
				queue_redraw()
			else:
				_dragging_pan = true
				_drag_start_pos = event.position
				_drag_moved = false
		else:
			var was_drag: bool = _drag_moved
			_dragging_pan = false
			_drag_moved = false
			if not was_drag:
				var hovered: Dictionary = _find_hovered_target(event.position, true)
				if not hovered.is_empty():
					if hovered.has("intercept_course"):
						intercept_option_clicked.emit(hovered["intercept_course"])
					elif hovered.has("contact_id"):
						contact_clicked.emit(hovered["contact_id"])


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover_active = false
		queue_redraw()


func _draw() -> void:
	var bg_col: Color = Color(0.012, 0.025, 0.047).lerp(Color(0.014, 0.013, 0.017), _red_alert_blend)
	draw_rect(Rect2(Vector2.ZERO, size), bg_col, true)
	_hover_targets.clear()
	if _system_map_mode:
		_draw_full_system_map()
	else:
		_draw_star_system_backdrop()
		_draw_range_rings()
		_draw_tactical_contacts()
	_draw_warspite_mini_status()
	_draw_cic_vignette()
	if _hover_active:
		_draw_hover_tooltip()


func _draw_dashed_circle(center: Vector2, radius: float, color: Color, width: float = 1.2, dash_count: int = 48) -> void:
	if radius < 3.0 or radius > 4000.0:
		return
	var step: float = TAU / float(dash_count)
	for i in range(dash_count):
		var a0: float = float(i) * step
		var a1: float = a0 + step * 0.52
		draw_arc(center, radius, a0, a1, 4, color, width)


func _draw_dotted_circle(
	center: Vector2,
	radius: float,
	color: Color,
	dot_radius: float = 1.25,
	dot_spacing_px: float = 9.0
) -> void:
	if radius < 3.0 or radius > 4000.0:
		return
	var dot_count: int = clampi(int(round(TAU * radius / maxf(4.0, dot_spacing_px))), 24, 360)
	var step: float = TAU / float(dot_count)
	var cull_rect: Rect2 = Rect2(
		Vector2(-dot_radius - 2.0, -dot_radius - 2.0),
		size + Vector2(dot_radius * 2.0 + 4.0, dot_radius * 2.0 + 4.0)
	)
	for i in range(dot_count):
		var angle: float = float(i) * step
		var pt: Vector2 = center + Vector2(cos(angle), sin(angle)) * radius
		if cull_rect.has_point(pt):
			draw_circle(pt, dot_radius, color)


func _draw_missile_range_ring(
	origin: Vector2,
	range_lm: float,
	lm_scale: float,
	color: Color,
	show_label: bool = true
) -> void:
	if range_lm <= 0.0:
		return
	var radius: float = range_lm * lm_scale
	if radius < 4.0 or radius > 4000.0:
		return
	_draw_dotted_circle(origin, radius, Color(color, 0.58), 1.25, 9.0)
	if show_label:
		var label_pt: Vector2 = origin + Vector2(cos(-PI * 0.25), sin(-PI * 0.25)) * radius + Vector2(5.0, -4.0)
		if label_pt.x > 8.0 and label_pt.x < size.x - 86.0 and label_pt.y > 16.0 and label_pt.y < size.y - 8.0:
			draw_string(
				ThemeDB.fallback_font,
				label_pt,
				"MSL %.1f lm" % range_lm,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1.0,
				9,
				Color(color, 0.78)
			)


func _draw_star_system_backdrop() -> void:
	var sys: Dictionary = _picture.get("star_system", {})
	if sys.is_empty():
		return
	var center: Vector2 = _get_tactical_center()
	var lm_scale: float = minf(size.x * 0.052, size.y * 0.13) * _zoom_factor
	var star_screen: Vector2 = _to_screen(sys["star_position_lm"], center, lm_scale)
	var star_col: Color = sys.get("star_color", Color(1.0, 0.98, 0.90))

	# Dashed amber Hyper-Limit arc (real astronomical boundary!)
	var hl_r: float = float(sys["hyper_limit_lm"]) * lm_scale
	var hyper_on: bool = bool(_picture.get("hyper_out_active", false))
	_draw_dashed_circle(star_screen, hl_r, Color(COLOR_PREDICTION, 0.78 if hyper_on else 0.34), 2.0 if hyper_on else 1.4, 72)
	if hyper_on:
		var b_rel: Vector2 = _picture.get("hyper_boundary_rel_lm", Vector2.ZERO)
		var b_pt: Vector2 = _to_screen(b_rel, center, lm_scale)
		_draw_dashed_line(center, b_pt, Color(COLOR_PREDICTION, 0.92))
		draw_circle(b_pt, 4.5, COLOR_PREDICTION)
		var h_eta: int = int(ceil(float(_picture.get("hyper_eta_seconds", 0.0))))
		var h_dist: float = float(_picture.get("hyper_distance_lm", 0.0))
		var h_mid: Vector2 = (center + b_pt) * 0.5
		draw_string(
			ThemeDB.fallback_font,
			h_mid + Vector2(8.0, -6.0),
			"HYPER OUT  ·  ETA %02d:%02d (%.2f lm)" % [h_eta / 60, h_eta % 60, h_dist],
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			10,
			COLOR_PREDICTION
		)
	var conv_st: Dictionary = _picture.get("convoy_status", {})
	if bool(conv_st.get("active", false)):
		var g_rel: Vector2 = conv_st.get("gate_rel_lm", Vector2.ZERO)
		var g_pt: Vector2 = _to_screen(g_rel, center, lm_scale)
		_draw_dashed_line(center, g_pt, Color(COLOR_FRIENDLY, 0.42))
		draw_arc(g_pt, 14.0, 0.0, TAU, 32, Color(COLOR_FRIENDLY, 0.92), 2.0, true)
		draw_circle(g_pt, 4.5, COLOR_FRIENDLY)
		draw_string(
			ThemeDB.fallback_font,
			g_pt + Vector2(16.0, -4.0),
			"%s  (%d/%d EXTRACTED)" % [str(conv_st.get("gate_label", "VESPERA JUMP GATE")), int(conv_st.get("extracted", 0)), int(conv_st.get("total", 6))],
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			10,
			COLOR_FRIENDLY
		)
	var vip_st: Dictionary = _picture.get("vip_status", {})
	if bool(vip_st.get("active", false)) and bool(vip_st.get("ambush_triggered", false)):
		var v_rel: Vector2 = vip_st.get("extract_rel_lm", Vector2.ZERO)
		var v_pt: Vector2 = _to_screen(v_rel, center, lm_scale)
		draw_arc(v_pt, 15.0, 0.0, TAU, 32, Color(COLOR_PREDICTION, 0.95), 2.0, true)
		draw_circle(v_pt, 4.5, COLOR_PREDICTION)
		draw_string(
			ThemeDB.fallback_font,
			v_pt + Vector2(16.0, -4.0),
			"%s  (%.2f lm)" % [str(vip_st.get("extract_label", "USFN HYPER-LIMIT ESCAPE")), float(vip_st.get("dist_to_hyper_lm", 0.0))],
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			10,
			COLOR_PREDICTION
		)
	var flag_wp_info: Dictionary = _picture.get("flagship", {})
	if bool(flag_wp_info.get("waypoint_active", false)) and not bool(_picture.get("hyper_out_active", false)):
		var wp_rel: Vector2 = flag_wp_info.get("waypoint_rel_lm", Vector2.ZERO)
		if wp_rel.length() > 0.08:
			var wp_pt: Vector2 = _to_screen(wp_rel, center, lm_scale)
			_draw_dashed_line(center, wp_pt, Color(COLOR_PREDICTION, 0.72))
			var wp_diamond: PackedVector2Array = PackedVector2Array([
				wp_pt + Vector2(0.0, -7.0),
				wp_pt + Vector2(7.0, 0.0),
				wp_pt + Vector2(0.0, 7.0),
				wp_pt + Vector2(-7.0, 0.0),
				wp_pt + Vector2(0.0, -7.0)
			])
			draw_polyline(wp_diamond, COLOR_PREDICTION, 1.8, true)
			draw_circle(wp_pt, 2.5, COLOR_PREDICTION)
			var wp_eta: int = int(ceil(float(flag_wp_info.get("waypoint_eta_s", 0.0))))
			draw_string(
				ThemeDB.fallback_font,
				wp_pt + Vector2(11.0, -4.0),
				"NAV WAYPOINT (%.1f lm · ETA %02d:%02d)" % [wp_rel.length(), wp_eta / 60, wp_eta % 60],
				HORIZONTAL_ALIGNMENT_LEFT,
				-1.0,
				10,
				COLOR_PREDICTION
			)

	# Subtle orbital rings + bodies (Caledon I, Caledon Prime stations)
	var font: Font = ThemeDB.fallback_font
	# Pre-pass: reserve label rects of primary planets so nearby moons/bodies never overprint them
	var reserved_label_rects: Array[Rect2] = []
	for pb in sys.get("bodies", []):
		if pb["id"] == "caledon_prime" or pb["id"] == "tarsis_iv" or pb["id"] == "new_geneva_ii":
			var pb_screen: Vector2 = _to_screen(pb["position_lm"], center, lm_scale)
			var pb_rad: float = maxf(10.0, float(pb.get("radius_px", 11.0)))
			var pb_w: float = font.get_string_size(str(pb.get("name", "")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9).x
			reserved_label_rects.append(Rect2(pb_screen + Vector2(-46.0, -pb_rad - 20.0), Vector2(pb_w, 13.0)))
			reserved_label_rects.append(Rect2(pb_screen - Vector2(pb_rad + 6.0, pb_rad + 6.0), Vector2(pb_rad + 6.0, pb_rad + 6.0) * 2.0))
	for b in sys.get("bodies", []):
		var orb_r: float = float(b["orbit_lm"]) * lm_scale
		if orb_r < 2800.0:
			draw_arc(star_screen, orb_r, 0.0, TAU, 96, Color(b["color"], 0.16), 1.0)
		var b_screen: Vector2 = _to_screen(b["position_lm"], center, lm_scale)
		if b["id"] == "caledon_prime" or b["id"] == "tarsis_iv" or b["id"] == "new_geneva_ii":
			if _picture.get("engine_mode", false):
				var p_rad: float = maxf(10.0, float(b.get("radius_px", 11.0)))
				var p_col: Color = b.get("color", Color(0.32, 0.78, 0.66))
				draw_circle(b_screen, p_rad + 6.0, Color(p_col, 0.14))
				draw_arc(b_screen, p_rad + 5.5, 0.0, TAU, 36, Color(p_col, 0.52), 1.3)
				draw_circle(b_screen, p_rad, Color(p_col, 0.82))
				draw_string(font, b_screen + Vector2(-46.0, -p_rad - 10.0), str(b.get("name", "")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, Color(p_col, 0.92))
				var b_cid: String = "body:" + str(b["id"])
				if _selected_contact_id == b_cid:
					_draw_target_lock_reticle(b_screen, p_rad + 10.0, Color(1.0, 0.88, 0.22), "ORBIT")
				_hover_targets.append({
					"position": b_screen,
					"hit_radius": maxf(20.0, p_rad + 10.0),
					"contact_id": b_cid,
					"title": str(b.get("name", "")),
					"accent": p_col,
					"lines": [
						"Orbit: %.2f AU (%.1f lm from %s)" % [float(b.get("orbit_au", 0.0)), float(b.get("orbit_lm", 0.0)), sys["star_name"]],
						str(b.get("notes", "")),
						"Click to select & plot orbital route in Astrogator."
					]
				})
			# Draw orbital stations evenly spaced outside the planet halo with outward-facing labels
			var st_list: Array = b.get("stations", [])
			var st_count: int = maxi(1, st_list.size())
			var st_orbit_r: float = maxf(24.0, float(b.get("radius_px", 11.0)) + 15.0)
			var orbit_time: float = float(_picture.get("sim_time", 0.0))
			for si in range(st_list.size()):
				var sa: float = fmod(orbit_time * 0.0018 + float(si) * (TAU / float(st_count)) + 0.45, TAU)
				var dir_st: Vector2 = Vector2(cos(sa), sin(sa))
				var sp: Vector2 = b_screen + dir_st * st_orbit_r
				draw_rect(Rect2(sp - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color(COLOR_GHOST, 0.85), true)
				if _zoom_factor >= 0.95:
					var st_name: String = str(st_list[si])
					var text_w: float = font.get_string_size(st_name, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 8).x
					var lx: float = sp.x + 6.0 if dir_st.x >= 0.0 else sp.x - text_w - 6.0
					var ly: float = sp.y + (9.0 if dir_st.y > 0.35 else (-4.0 if dir_st.y < -0.35 else 3.0))
					# Avoid overprinting the planet name or other station labels
					var st_cands: Array[Vector2] = [
						Vector2(lx, ly),
						Vector2(sp.x - text_w * 0.5, sp.y + 13.0),
						Vector2(sp.x + 6.0 if dir_st.x < 0.0 else sp.x - text_w - 6.0, ly),
						Vector2(lx, sp.y + 16.0),
						Vector2(lx, sp.y - 18.0),
						Vector2(sp.x + 10.0, sp.y + 24.0),
						Vector2(sp.x + 10.0, sp.y - 26.0)
					]
					var st_pos: Vector2 = st_cands[0]
					for sc in st_cands:
						var sc_rect: Rect2 = Rect2(sc + Vector2(0.0, -9.0), Vector2(text_w, 11.0))
						var sc_clash: bool = false
						for rr2 in reserved_label_rects:
							if sc_rect.intersects(rr2):
								sc_clash = true
								break
						if not sc_clash:
							st_pos = sc
							break
					reserved_label_rects.append(Rect2(st_pos + Vector2(0.0, -9.0), Vector2(text_w, 11.0)))
					draw_string(font, st_pos, st_name, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 8, Color(COLOR_GHOST, 0.72))
				_hover_targets.append({
					"position": sp,
					"hit_radius": 9.0,
					"accent": COLOR_GHOST,
					"title": str(st_list[si]),
					"lines": ["Orbital facility · %s" % str(b.get("name", ""))]
				})
		elif b_screen.x > -30.0 and b_screen.x < size.x + 30.0 and b_screen.y > -30.0 and b_screen.y < size.y + 30.0:
			var rad: float = float(b["radius_px"])
			draw_circle(b_screen, rad, Color(b["color"], 0.85))
			var sn_txt: String = str(b["short_name"])
			var sn_w: float = font.get_string_size(sn_txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9).x
			var label_candidates: Array[Vector2] = [
				b_screen + Vector2(rad + 4.0, 3.0),
				b_screen + Vector2(-sn_w * 0.5, rad + 13.0),
				b_screen + Vector2(-sn_w - rad - 4.0, 3.0),
				b_screen + Vector2(-sn_w * 0.5, -rad - 6.0)
			]
			var label_pos: Vector2 = label_candidates[0]
			for cand in label_candidates:
				var cand_rect: Rect2 = Rect2(cand + Vector2(0.0, -10.0), Vector2(sn_w, 13.0))
				var clash: bool = false
				for rr in reserved_label_rects:
					if cand_rect.intersects(rr):
						clash = true
						break
				if not clash:
					label_pos = cand
					break
			reserved_label_rects.append(Rect2(label_pos + Vector2(0.0, -10.0), Vector2(sn_w, 13.0)))
			draw_string(font, label_pos, sn_txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, Color(b["color"], 0.80))
			var ob_cid: String = "body:" + str(b["id"])
			if _selected_contact_id == ob_cid:
				_draw_target_lock_reticle(b_screen, rad + 9.0, Color(1.0, 0.88, 0.22), "ORBIT")
			_hover_targets.append({
				"position": b_screen,
				"hit_radius": maxf(14.0, rad + 8.0),
				"contact_id": ob_cid,
				"title": b["name"],
				"accent": b["color"],
				"lines": [
					"Orbit: %.2f AU (%.1f lm from %s)" % [float(b["orbit_au"]), float(b["orbit_lm"]), sys["star_name"]],
					b["notes"],
					"Click to select & plot orbital route in Astrogator."
				]
			})

	# Primary Star Caledon (F8V) glow when on-screen or near edge
	if star_screen.x > -80.0 and star_screen.x < size.x + 80.0 and star_screen.y > -80.0 and star_screen.y < size.y + 80.0:
		draw_circle(star_screen, 16.0, Color(star_col, 0.14))
		draw_circle(star_screen, 9.0, Color(star_col, 0.35))
		draw_circle(star_screen, 5.2, star_col)
		draw_string(font, star_screen + Vector2(10.0, 4.0), "CALEDON (F8V)", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, Color(star_col, 0.88))
		_hover_targets.append({
			"position": star_screen,
			"hit_radius": 16.0,
			"title": "%s STAR  (%s)" % [sys["star_name"].to_upper(), sys["spectral_class"]],
			"accent": star_col,
			"lines": [
				"Mass: %.2f M☉  ·  Hyper-Limit: %.1f lm (%.2f AU)" % [float(sys["star_mass_solar"]), float(sys["hyper_limit_lm"]), float(sys["hyper_limit_au"])],
				"TG 14.2 distance to star: %.1f lm" % float(sys["flagship_star_dist_lm"])
			]
		})


func _draw_full_system_map() -> void:
	# Star-centered true-scale Caledon Astronomical System Atlas (shows 0 -> 55 lm including Goliath & Hyper-Junctions!)
	var sys: Dictionary = _picture.get("star_system", {})
	if sys.is_empty():
		return
	var font: Font = ThemeDB.fallback_font
	var star_center: Vector2 = Vector2(size.x * 0.52, size.y * 0.52)
	var max_r_px: float = minf(size.x * 0.44, size.y * 0.44)
	var lm_scale: float = max_r_px / 54.0
	var star_col: Color = sys.get("star_color", Color(1.0, 0.98, 0.90))
	var star_rel_to_fg: Vector2 = sys["star_position_lm"]

	# Subtle astronomical AU reference grid
	var grid_col: Color = COLOR_PANEL_EDGE.lerp(Color(0.32, 0.14, 0.15), _red_alert_blend)
	draw_line(Vector2(0.0, star_center.y), Vector2(size.x, star_center.y), Color(grid_col, 0.18), 1.0)
	draw_line(Vector2(star_center.x, 0.0), Vector2(star_center.x, size.y), Color(grid_col, 0.18), 1.0)

	# System Atlas header stamp (bottom-left)
	var sys_name_up: String = str(sys.get("system_name", "Caledon")).to_upper()
	var spec_short: String = str(sys.get("spectral_class", "F8V")).split(" ")[0]
	var hl_lm: float = float(sys.get("hyper_limit_lm", 16.4))
	var hl_au: float = float(sys.get("hyper_limit_au", 1.97))
	var star_mass: float = float(sys.get("star_mass_solar", 1.18))
	draw_string(
		font,
		Vector2(14.0, size.y - 26.0),
		"%s SYSTEM ATLAS  ·  %s (%.2f M☉)  ·  HYPER-LIMIT %.1f lm (%.2f AU)  ·  SCROLL UP FOR TACTICAL" % [
			sys_name_up, spec_short, star_mass, hl_lm, hl_au
		],
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		10,
		Color(COLOR_PREDICTION, 0.85)
	)

	# 1. Hyper-Limit ring
	var hl_r: float = hl_lm * lm_scale
	_draw_dashed_circle(star_center, hl_r, Color(COLOR_PREDICTION, 0.72), 1.6, 56)
	draw_string(
		font,
		star_center + Vector2(-42.0, -hl_r - 5.0),
		"HYPER-LIMIT %.1f lm" % hl_lm,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		9,
		COLOR_PREDICTION
	)

	# 2. Planets, orbital rings, stations & Trojan sensor buoys
	for b in sys.get("bodies", []):
		var orb_r: float = float(b["orbit_lm"]) * lm_scale
		var b_col: Color = b["color"]
		draw_arc(star_center, orb_r, 0.0, TAU, 96, Color(b_col, 0.28), 1.1)
		var ang: float = float(b["angle_rad"])
		var b_pos: Vector2 = star_center + Vector2(cos(ang), -sin(ang)) * orb_r
		var rad: float = float(b["radius_px"])
		if b.get("has_rings", false):
			# Tilted silicate-ice ring ellipse around Caledon III (Goliath)
			var ring_pts: PackedVector2Array = PackedVector2Array()
			for ri in range(33):
				var ra: float = float(ri) * TAU / 32.0
				var rx: float = cos(ra) * (rad * 2.15)
				var ry: float = sin(ra) * (rad * 0.68)
				var rot: float = -0.35
				ring_pts.append(b_pos + Vector2(rx * cos(rot) - ry * sin(rot), rx * sin(rot) + ry * cos(rot)))
			draw_polyline(ring_pts, Color(0.86, 0.82, 0.74, 0.72), 1.8)
		draw_circle(b_pos, rad, b_col)
		draw_string(
			font,
			b_pos + Vector2(rad + 6.0, 3.0),
			"%s (%.2f AU)" % [b["short_name"], float(b["orbit_au"])],
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			9,
			b_col
		)
		var b_lines: Array = [
			"Orbit: %.2f AU  (%.1f lm from Caledon)" % [float(b["orbit_au"]), float(b["orbit_lm"])],
			b["notes"]
		]
		if not b.get("stations", []).is_empty():
			b_lines.append("Orbital Stations: " + ", ".join(b["stations"]))
		_hover_targets.append({
			"position": b_pos,
			"hit_radius": maxf(14.0, rad + 6.0),
			"title": b["name"],
			"accent": b_col,
			"lines": b_lines
		})

		# L4 / L5 Trojan CSDF covert sensor buoys
		for tr in b.get("trojans", []):
			var ta: float = float(tr["angle_rad"])
			var tp: Vector2 = star_center + Vector2(cos(ta), -sin(ta)) * orb_r
			var tri: PackedVector2Array = PackedVector2Array([
				tp + Vector2(0.0, -4.5),
				tp + Vector2(4.0, 3.5),
				tp + Vector2(-4.0, 3.5)
			])
			draw_colored_polygon(tri, Color(COLOR_GHOST, 0.85))
			draw_string(font, tp + Vector2(6.0, 3.0), tr["label"], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 8, Color(COLOR_GHOST, 0.72))
			_hover_targets.append({
				"position": tp,
				"hit_radius": 12.0,
				"title": tr["label"],
				"accent": COLOR_GHOST,
				"lines": [
					"Orbit: Goliath Trojan Point (6.1 AU / 50.7 lm)",
					"Covert CSDF passive gravitic picket array."
				]
			})

	# 3. Primary Star
	var star_name_up: String = str(sys.get("star_name", "Caledon")).to_upper()
	draw_circle(star_center, 18.0, Color(star_col, 0.14))
	draw_circle(star_center, 11.0, Color(star_col, 0.36))
	draw_circle(star_center, 6.2, star_col)
	draw_string(font, star_center + Vector2(10.0, 4.0), "%s (%s)" % [star_name_up, spec_short], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, star_col)
	_hover_targets.append({
		"position": star_center,
		"hit_radius": 16.0,
		"title": "%s  (%s)" % [star_name_up, str(sys.get("spectral_class", "F8V")).to_upper()],
		"accent": star_col,
		"lines": [
			"Mass: %.2f M☉  ·  Hyper-Limit: %.1f lm (%.2f AU)" % [star_mass, hl_lm, hl_au],
			"Control: " + str(sys.get("faction_tag", "CSDF · Neutral"))
		]
	})

	# 4. Live Task Group 14.2 & Reported Hostile Contacts inside the real system!
	var fg_world_from_star: Vector2 = -star_rel_to_fg
	var fg_screen: Vector2 = star_center + Vector2(fg_world_from_star.x, -fg_world_from_star.y) * lm_scale
	var fg_msl_range_lm: float = (
		float(_picture.get("flagship", {}).get("strike_range_lm", 7.5))
		if _picture.get("engine_mode", false)
		else float(_picture.get("missile_range_lm", 7.0))
	)
	_draw_missile_range_ring(fg_screen, fg_msl_range_lm, lm_scale, COLOR_FRIENDLY, false)
	draw_arc(fg_screen, 7.5 + sin(_sweep_phase * TAU) * 1.5, 0.0, TAU, 24, Color(COLOR_FRIENDLY, 0.75), 1.4)
	draw_circle(fg_screen, 4.0, COLOR_FRIENDLY)
	draw_string(font, fg_screen + Vector2(-42.0, -9.0), "TG 14.2", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, COLOR_FRIENDLY)
	if _picture.get("engine_mode", false):
		for u in _picture.get("units", []):
			if str(u.get("iff_name", "")) != "FRIENDLY" or bool(u.get("is_flagship", false)):
				continue
			var u_status: String = str(u.get("status_name", "ACTIVE"))
			if u_status == "DESTROYED" or u_status == "HYPERED_OUT":
				continue
			if str(u.get("follow_leader_id", "")).is_empty():
				var u_rel_lm: Vector2 = u.get("true_pos_lm", Vector2.ZERO)
				var u_from_star: Vector2 = fg_world_from_star + u_rel_lm
				var u_screen: Vector2 = star_center + Vector2(u_from_star.x, -u_from_star.y) * lm_scale
				_draw_missile_range_ring(u_screen, float(u.get("strike_range_lm", 0.0)), lm_scale, COLOR_FRIENDLY, false)

	var tracks: Dictionary = _picture.get("tracks", {})
	for cid in ["destroyers", "cruisers"]:
		var trk: Dictionary = tracks.get(cid, {})
		if trk.get("available", false):
			var rel_lm: Vector2 = trk.get("ghost_position_lm", Vector2.ZERO)
			var from_star: Vector2 = fg_world_from_star + rel_lm
			var cs: Vector2 = star_center + Vector2(from_star.x, -from_star.y) * lm_scale
			draw_circle(cs, 3.6, COLOR_ENEMY)
			draw_string(font, cs + Vector2(6.0, 3.0), "CL ×2" if cid == "cruisers" else "DD ×2", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 8, COLOR_ENEMY)

	# 5. Outer Hyper-Junction Bearing Vectors (Concordia Station, Solace, New Geneva)
	var j_rad: float = max_r_px + 14.0
	for j in sys.get("hyper_junctions", []):
		var ja: float = float(j["angle_rad"])
		var dir_s: Vector2 = Vector2(cos(ja), -sin(ja))
		var p0: Vector2 = star_center + dir_s * (j_rad - 24.0)
		var p1: Vector2 = star_center + dir_s * j_rad
		p1.x = clampf(p1.x, 34.0, size.x - 125.0)
		p1.y = clampf(p1.y, 30.0, size.y - 36.0)
		var jcol: Color = j["color"]
		draw_line(p0, p1, Color(jcol, 0.78), 1.8)
		var d_n: Vector2 = (p1 - p0).normalized()
		var side_n: Vector2 = Vector2(-d_n.y, d_n.x)
		draw_colored_polygon(PackedVector2Array([p1, p1 - d_n * 8.0 + side_n * 4.0, p1 - d_n * 8.0 - side_n * 4.0]), jcol)
		draw_string(font, p1 + Vector2(6.0, -2.0), "→ " + j["destination"], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, jcol)
		draw_string(font, p1 + Vector2(6.0, 9.0), j["faction"], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 8, Color(jcol, 0.70))
		_hover_targets.append({
			"position": p1,
			"hit_radius": 16.0,
			"title": "HYPER-JUNCTION  →  " + j["destination"],
			"accent": jcol,
			"lines": [
				"Control: " + j["faction"],
				"Cross outside the 16.4 lm Hyper-Limit to translate along this corridor."
			]
		})


func _draw_range_rings() -> void:
	var center: Vector2 = _get_tactical_center()
	var light_minute_scale: float = minf(size.x * 0.052, size.y * 0.13) * _zoom_factor
	var ring_col: Color = COLOR_PANEL_EDGE.lerp(Color(0.32, 0.14, 0.15), _red_alert_blend)
	var tick_col: Color = COLOR_MUTED.lerp(Color(0.62, 0.44, 0.44), _red_alert_blend)
	# Subtle CIC crosshair axes
	draw_line(Vector2(0.0, center.y), Vector2(size.x, center.y), Color(ring_col, 0.22), 1.0)
	draw_line(Vector2(center.x, 0.0), Vector2(center.x, size.y), Color(ring_col, 0.22), 1.0)
	for range_minutes in [2.0, 4.0, 6.0]:
		var radius: float = range_minutes * light_minute_scale
		draw_arc(
			center,
			radius,
			0.0,
			TAU,
			72,
			Color(ring_col, 0.65),
			1.0
		)
		draw_string(
			ThemeDB.fallback_font,
			center + Vector2(-12.0, -radius - 4.0),
			"%d lm" % int(range_minutes),
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			10,
			tick_col
		)
	# Subtle expanding CIC sensor sweep pulse
	var sweep_r: float = _sweep_phase * 6.8 * light_minute_scale
	var sweep_alpha: float = (1.0 - _sweep_phase) * 0.26
	if sweep_r > 4.0 and sweep_alpha > 0.01:
		var sweep_col: Color = COLOR_GHOST.lerp(COLOR_ALERT, _red_alert_blend * 0.7)
		draw_arc(center, sweep_r, 0.0, TAU, 72, Color(sweep_col, sweep_alpha), 1.6)


func _draw_warspite_mini_status() -> void:
	var def: Dictionary = {}
	if _picture.get("engine_mode", false) and _picture.has("flagship"):
		var f: Dictionary = _picture["flagship"]
		var asp_idx: int = int(f.get("presented_aspect", 0))
		var asp_names: Array[String] = ["FORE", "PORT", "STARBOARD", "AFT"]
		var asp_str: String = asp_names[clampi(asp_idx, 0, 3)]
		def = {
			"presented_aspect": asp_str,
			"aspect_shielded": asp_str == "PORT" or asp_str == "STARBOARD",
			"hull_hp": float(f.get("hull_pct", 100.0)),
			"max_hull_hp": 100.0,
			"port_sidewall_hp": float(f.get("port_sw_pct", 100.0)),
			"max_sidewall_hp": 100.0,
			"starboard_sidewall_hp": float(f.get("stbd_sw_pct", 100.0)),
			"pd_probability": float(f.get("pd_pct", 25.0)) / 100.0,
			"screen_pd_bonus_active": float(f.get("pd_pct", 25.0)) > 26.0
		}
	else:
		return
	var box: Rect2 = Rect2(Vector2(10.0, 10.0), Vector2(168.0, 76.0))
	var bg: Color = Color(0.016, 0.032, 0.056, 0.86).lerp(Color(0.028, 0.020, 0.022, 0.90), _red_alert_blend)
	var border: Color = COLOR_PANEL_EDGE.lerp(Color(0.42, 0.16, 0.16), _red_alert_blend)
	if _hit_flash > 0.05:
		border = border.lerp(COLOR_ALERT, _hit_flash)
	draw_rect(box, bg, true)
	draw_rect(box, border, false, 1.4 if _hit_flash > 0.1 else 1.0)

	var font: Font = ThemeDB.fallback_font
	draw_string(font, box.position + Vector2(8.0, 14.0), "WARSPITE  ·  %s" % def["presented_aspect"], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, COLOR_FRIENDLY if def["aspect_shielded"] else COLOR_ALERT)

	var ship_c: Vector2 = box.position + Vector2(44.0, 44.0)
	var hull_pct: float = clampf(def["hull_hp"] / maxf(1.0, def["max_hull_hp"]), 0.0, 1.0)
	var port_pct: float = clampf(def["port_sidewall_hp"] / maxf(1.0, def["max_sidewall_hp"]), 0.0, 1.0)
	var stbd_pct: float = clampf(def["starboard_sidewall_hp"] / maxf(1.0, def["max_sidewall_hp"]), 0.0, 1.0)

	# Stylized top-down Warspite silhouette wedge pointing right (+X)
	var hull_col: Color = COLOR_FRIENDLY.lerp(COLOR_ALERT, maxf(1.0 - hull_pct, _hit_flash))
	var poly: PackedVector2Array = PackedVector2Array([
		ship_c + Vector2(28.0, 0.0),
		ship_c + Vector2(8.0, -7.0),
		ship_c + Vector2(-22.0, -10.0),
		ship_c + Vector2(-26.0, 0.0),
		ship_c + Vector2(-22.0, 10.0),
		ship_c + Vector2(8.0, 7.0)
	])
	draw_colored_polygon(poly, Color(hull_col, 0.35 + 0.45 * hull_pct))
	draw_polyline(poly + PackedVector2Array([poly[0]]), hull_col, 1.4)

	# Port (top) & Starboard (bottom) sidewall shield arcs
	var port_presented: bool = (def["presented_aspect"] == "PORT")
	var stbd_presented: bool = (def["presented_aspect"] == "STARBOARD")
	var port_col: Color = (COLOR_GHOST if port_presented else COLOR_FRIENDLY) if port_pct > 0.25 else COLOR_ALERT
	var stbd_col: Color = (COLOR_GHOST if stbd_presented else COLOR_FRIENDLY) if stbd_pct > 0.25 else COLOR_ALERT
	if port_pct > 0.01:
		draw_line(ship_c + Vector2(-22.0, -15.0), ship_c + Vector2(-22.0 + 44.0 * port_pct, -15.0), port_col, 3.0 if port_presented else 1.8)
	if stbd_pct > 0.01:
		draw_line(ship_c + Vector2(-22.0, 15.0), ship_c + Vector2(-22.0 + 44.0 * stbd_pct, 15.0), stbd_col, 3.0 if stbd_presented else 1.8)

	# Compact right-side numeric bars (PORT / HULL / STBD / PD)
	var rx: float = box.position.x + 84.0
	draw_string(font, Vector2(rx, box.position.y + 30.0), "P-SW %3.0f%%" % (port_pct * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, port_col)
	draw_string(font, Vector2(rx, box.position.y + 44.0), "HULL %3.0f%%" % (hull_pct * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, hull_col)
	draw_string(font, Vector2(rx, box.position.y + 58.0), "S-SW %3.0f%%" % (stbd_pct * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, stbd_col)
	draw_string(font, Vector2(rx, box.position.y + 71.0), "PD   %3.0f%%" % (def["pd_probability"] * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, COLOR_GHOST if def["screen_pd_bonus_active"] else COLOR_MUTED)


func _draw_cic_vignette() -> void:
	# Subtle dark-glass holotank edge vignette + steady thin crimson bezel in Battle Stations
	var edge_w: float = 14.0
	var edge_col: Color = Color(0.0, 0.0, 0.0, 0.32)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, edge_w)), edge_col, true)
	draw_rect(Rect2(Vector2(0.0, size.y - edge_w), Vector2(size.x, edge_w)), edge_col, true)
	draw_rect(Rect2(Vector2.ZERO, Vector2(edge_w, size.y)), edge_col, true)
	draw_rect(Rect2(Vector2(size.x - edge_w, 0.0), Vector2(edge_w, size.y)), edge_col, true)
	if _red_alert_blend > 0.05:
		draw_rect(Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0)), Color(0.58, 0.16, 0.16, 0.45 * _red_alert_blend), false, 1.5)


func _draw_tactical_contacts() -> void:
	if _picture.get("engine_mode", false):
		_draw_generic_combat_picture()
		return
	var center: Vector2 = _get_tactical_center()
	var light_minute_scale: float = minf(size.x * 0.052, size.y * 0.13) * _zoom_factor
	var tracks: Dictionary = _picture.get("tracks", {})
	var task_group: Vector2 = center
	var ghost_track: Dictionary = tracks.get("ghost", {})
	var ghost_position: Vector2 = _to_screen(
		ghost_track.get("ghost_position_lm", Vector2(6.0, 0.0)),
		center,
		light_minute_scale
	)
	var predicted_position: Vector2 = _to_screen(
		ghost_track.get("predicted_position_lm", Vector2(6.2, 0.1)),
		center,
		light_minute_scale
	)
	var destroyer_track: Dictionary = tracks.get("destroyers", {})
	var destroyer_position: Vector2 = _to_screen(
		destroyer_track.get("ghost_position_lm", Vector2(2.0, 0.8)),
		center,
		light_minute_scale
	)
	var planet_position: Vector2 = _to_screen(
		_picture.get("planet_position_lm", Vector2(10.0, 0.0)),
		center,
		light_minute_scale
	)

	var label_requests: Array[Dictionary] = []
	var obstacle_rects: Array[Rect2] = []

	_draw_missile_range_ring(
		task_group,
		float(_picture.get("missile_range_lm", 7.0)),
		light_minute_scale,
		COLOR_FRIENDLY
	)

	var origin_offset_lm: Vector2 = _picture.get("flagship_origin_offset_lm", Vector2.ZERO)
	if origin_offset_lm.length_squared() > 1.0e-6:
		var origin_screen: Vector2 = _to_screen(origin_offset_lm, center, light_minute_scale)
		draw_line(origin_screen, task_group, Color(COLOR_FRIENDLY, 0.55), 1.8)
		draw_circle(origin_screen, 3.0, Color(COLOR_FRIENDLY, 0.70))

	var vel_c: Vector2 = _picture.get("flagship_velocity_c", Vector2.ZERO)
	var speed_c: float = vel_c.length()
	var accel_vec: Vector2 = _picture.get("flagship_accel_vec", Vector2.ZERO)
	var accel_mps2: float = _picture.get("flagship_accel_mps2", 0.0)

	var vel_dir: Vector2 = Vector2.RIGHT
	if speed_c > 1.0e-6:
		vel_dir = Vector2(vel_c.x, -vel_c.y).normalized()
	elif _picture.get("hyper_out_active", false):
		vel_dir = Vector2.LEFT

	var thrust_dir: Vector2 = vel_dir
	var is_thrusting: bool = accel_mps2 > 500.0 and accel_vec.length_squared() > 1.0
	var thrust_ratio: float = clampf(accel_mps2 / 28000.0, 0.25, 1.0)
	if is_thrusting:
		thrust_dir = Vector2(accel_vec.x, -accel_vec.y).normalized()

	# 1. Velocity Vector (bright white arrow — always tangent to actual flight path)
	if speed_c > 1.0e-6:
		var vel_side: Vector2 = Vector2(-vel_dir.y, vel_dir.x)
		var vector_len: float = clampf(44.0 + speed_c * 2400.0, 44.0, 92.0)
		var arrow_tip: Vector2 = task_group + vel_dir * vector_len
		draw_line(task_group + vel_dir * 9.0, arrow_tip, Color.WHITE, 2.5)
		draw_colored_polygon(
			PackedVector2Array([
				arrow_tip + vel_dir * 4.0,
				arrow_tip - vel_dir * 8.0 + vel_side * 5.5,
				arrow_tip - vel_dir * 8.0 - vel_side * 5.5
			]),
			Color.WHITE
		)
	else:
		_draw_dashed_line(
			task_group + vel_dir * 14.0,
			task_group + vel_dir * 42.0,
			Color(COLOR_FRIENDLY, 0.55)
		)

	# 2. Thrust Vector & Engine Plume (amber — shows where engines push to bend the curve)
	var ship_side: Vector2 = Vector2(-thrust_dir.y, thrust_dir.x)
	if is_thrusting:
		var thrust_tip: Vector2 = task_group + thrust_dir * 34.0
		draw_line(task_group + thrust_dir * 9.0, thrust_tip, COLOR_PREDICTION, 2.0)
		var plume_base: Vector2 = task_group - thrust_dir * 9.0
		var plume_tip: Vector2 = task_group - thrust_dir * 26.0
		draw_colored_polygon(
			PackedVector2Array([
				plume_tip,
				plume_base + ship_side * 4.0,
				plume_base - ship_side * 4.0
			]),
			COLOR_PREDICTION
		)

	# 3. Directional flagship chevron oriented along thrust/heading vector
	draw_colored_polygon(
		PackedVector2Array([
			task_group + thrust_dir * 9.5,
			task_group - thrust_dir * 6.5 + ship_side * 6.0,
			task_group - thrust_dir * 3.5,
			task_group - thrust_dir * 6.5 - ship_side * 6.0
		]),
		COLOR_FRIENDLY
	)
	obstacle_rects.append(Rect2(task_group - Vector2(14.0, 14.0), Vector2(28.0, 28.0)))
	var aspect: String = _picture.get("presented_aspect", "FORE")
	if aspect == "PORT" or aspect == "STARBOARD":
		draw_arc(
			task_group,
			12.0,
			-PI * 0.35,
			PI * 0.35,
			20,
			COLOR_FRIENDLY,
			2.5
		)
	else:
		draw_arc(
			task_group,
			12.0,
			-PI * 0.25,
			PI * 0.25,
			14,
			COLOR_ALERT,
			1.8
		)

	var screen_established: bool = _picture.get("screen_formation_established", false)
	var screen_status: String = _picture.get("screen_order_status", "NOT_ISSUED")
	if screen_established:
		draw_arc(
			task_group,
			20.0,
			-PI * 0.45,
			PI * 0.45,
			24,
			COLOR_GHOST,
			2.0
		)
		draw_circle(task_group + Vector2(16.0, -11.0), 3.0, COLOR_GHOST)
		draw_circle(task_group + Vector2(16.0, 11.0), 3.0, COLOR_GHOST)
	elif screen_status == "ACTIVE":
		draw_arc(
			task_group,
			20.0,
			-PI * 0.45,
			PI * 0.45,
			18,
			Color(COLOR_PREDICTION, 0.65),
			1.5
		)

	var tg_label: String = "TG 14.2  [PD SCREEN]" if screen_established else "TG 14.2"
	label_requests.append({
		"anchor": task_group,
		"text": tg_label,
		"font_size": 11,
		"color": COLOR_FRIENDLY,
		"priority": 100,
		"radius": 22.0 if screen_established else 15.0,
		"preferred_dir": Vector2(-0.4, 1.0)
	})
	var screen_summary: String = (
		"Established (+35% PD)"
		if screen_established
		else ("Maneuvering" if screen_status == "ACTIVE" else "Standby")
	)
	_hover_targets.append({
		"position": task_group,
		"hit_radius": 24.0,
		"title": "TASK GROUP 14.2",
		"accent": COLOR_FRIENDLY,
		"lines": [
			"IFF: Allied Independent Republic (Verified)",
			"• RANS Warspite — Light Cruiser (CL, Vanguard-class)",
			"   Hull %.0f%%  ·  Port SW %.0f%%  ·  Stbd SW %.0f%%" % [
				_picture.get("hull_hp", 100.0),
				_picture.get("port_sidewall_hp", 100.0),
				_picture.get("starboard_sidewall_hp", 100.0)
			],
			"• RANS Spitfire — Destroyer (DD)  ·  CM / PD Screen",
			"• RANS Gallant — Destroyer (DD)  ·  Strike / Active EW",
			"Aspect: %s  ·  PD: %.0f%%  ·  Screen: %s" % [
				aspect,
				_picture.get("pd_probability", 0.25) * 100.0,
				screen_summary
			],
			"Velocity: %.4fc  ·  Burn: %.1f km/s²  ·  Course: %s" % [
				_picture.get("flagship_speed_c", 0.0),
				_picture.get("flagship_accel_mps2", 0.0) / 1000.0,
				_picture.get("intercept_course", "NONE")
			]
		]
	})

	var missile_tracks: Array = _picture.get("missile_tracks", [])
	var salvo_groups: Dictionary = {}
	for missile_track in missile_tracks:
		var kind: String = missile_track["kind"]
		var missile_position: Vector2 = _to_screen(
			missile_track["position_lm"],
			center,
			light_minute_scale
		)
		var origin_position: Vector2 = _to_screen(
			missile_track.get("origin_lm", Vector2.ZERO),
			center,
			light_minute_scale
		)
		var target_position: Vector2 = _to_screen(
			missile_track.get("target_lm", missile_track["position_lm"]),
			center,
			light_minute_scale
		)
		var missile_color: Color = COLOR_PREDICTION
		if kind == "INBOUND":
			missile_color = COLOR_ENEMY
		elif kind == "OFFENSIVE":
			missile_color = COLOR_GHOST
		elif kind == "ENEMY_CM":
			missile_color = Color(1.0, 0.56, 0.24)
		elif kind == "BROADSIDE":
			missile_color = COLOR_FRIENDLY

		draw_line(
			origin_position,
			missile_position,
			Color(missile_color, 0.35),
			1.2
		)
		_draw_dashed_line(
			missile_position,
			target_position,
			Color(missile_color, 0.25)
		)

		var travel_dir: Vector2 = (target_position - origin_position)
		if travel_dir.length_squared() <= 1.0e-6:
			travel_dir = Vector2.RIGHT
		else:
			travel_dir = travel_dir.normalized()
		_draw_missile_chevron(missile_position, travel_dir, missile_color)

		var wave_name: String = str(missile_track.get("wave", ""))
		var group_key: String = (kind + ":" + wave_name) if (kind == "INBOUND" and not wave_name.is_empty()) else kind
		if not salvo_groups.has(group_key):
			salvo_groups[group_key] = {
				"kind": kind,
				"wave": wave_name,
				"count": 0,
				"pos_sum": Vector2.ZERO,
				"eta_seconds": missile_track.get("eta_seconds", 0.0),
				"hit_probability": missile_track.get("hit_probability", -1.0),
				"color": missile_color
			}
		var grp: Dictionary = salvo_groups[group_key]
		grp["count"] += 1
		grp["pos_sum"] += missile_position
		grp["eta_seconds"] = minf(grp["eta_seconds"], missile_track.get("eta_seconds", 0.0))

	for group_key in salvo_groups:
		var grp: Dictionary = salvo_groups[group_key]
		var kind: String = str(grp.get("kind", group_key))
		var wave_tag: String = str(grp.get("wave", ""))
		var count: int = grp["count"]
		var centroid: Vector2 = grp["pos_sum"] / float(count)
		var missile_color: Color = grp["color"]
		var base_name: String = "COUNTER MSL"
		if kind == "INBOUND":
			base_name = ("%s MSL" % wave_tag) if not wave_tag.is_empty() else "INBOUND MSL"
		elif kind == "OFFENSIVE":
			base_name = "STRIKE MSL"
		elif kind == "ENEMY_CM":
			base_name = "HEGEMONY CM"
		elif kind == "BROADSIDE":
			base_name = "BROADSIDE MSL"
		var salvo_label: String = (
			"%s ×%d" % [base_name, count] if count > 1 else base_name
		)
		obstacle_rects.append(Rect2(centroid - Vector2(8.0, 8.0), Vector2(16.0, 16.0)))
		label_requests.append({
			"anchor": centroid,
			"text": salvo_label,
			"font_size": 9,
			"color": missile_color,
			"priority": 95,
			"radius": 10.0,
			"preferred_dir": Vector2(0.0, -1.0)
		})
		var eta_sec: float = grp["eta_seconds"]
		var eta_text: String = "%02d:%02d" % [int(eta_sec) / 60, int(eta_sec) % 60]
		var msl_lines: Array[String] = []
		if kind == "INBOUND":
			msl_lines = [
				"Salvo: %d active anti-ship missiles" % count,
				"Origin: %s  ·  Speed: 0.4c" % str(grp.get("launcher_name", "Hostile Contact")),
				"Target: Task Group 14.2  ·  Time to impact: " + eta_text
			]
		elif kind == "COUNTER":
			msl_lines = [
				"Salvo: %d active counter-missiles (PN Guided)" % count,
				"Launcher: RANS Spitfire (DD)  ·  Speed: 0.4c",
				"Intercept ETA: %s  ·  Per-missile P=%.0f%%" % [
					eta_text,
					grp["hit_probability"] * 100.0
				]
			]
		elif kind == "ENEMY_CM":
			var cm_src_lbl: String = str(grp.get("launcher_name", "Hostile Warship"))
			msl_lines = [
				"Salvo: %d hostile counter-missiles" % count,
				"Launcher: %s" % cm_src_lbl,
				"Target: Intercepting Republic Broadside  ·  ETA %s (P=%.0f%%)" % [
					eta_text,
					grp["hit_probability"] * 100.0
				]
			]
		elif kind == "BROADSIDE":
			var br_tgt_lbl: String = str(grp.get("target_name", "Hostile Contact"))
			msl_lines = [
				"Salvo: %d active broadside missiles (PN Guided)" % count,
				"Launcher: RANS Warspite (CL)  ·  Speed: 0.4c",
				"Target: %s  ·  ETA %s (P=%.0f%%)" % [
					br_tgt_lbl,
					eta_text,
					grp["hit_probability"] * 100.0
				]
			]
		else:
			msl_lines = [
				"Salvo: %d active strike missiles (PN Guided)" % count,
				"Launcher: RANS Gallant (DD)  ·  Speed: 0.4c",
				"Target: Forward Destroyer Wing  ·  ETA %s (P=%.0f%%)" % [
					eta_text,
					grp["hit_probability"] * 100.0
				]
			]
		var target_entry: Dictionary = {
			"position": centroid,
			"hit_radius": 20.0,
			"title": salvo_label,
			"accent": missile_color,
			"lines": msl_lines
		}
		if kind == "INBOUND":
			var w_id: String = str(grp.get("wave", ""))
			target_entry["contact_id"] = ("inbound_salvo:" + w_id) if not w_id.is_empty() else "inbound_salvo"
		_hover_targets.append(target_entry)

	if _picture.has("intercept_position_lm"):
		var intercept_position: Vector2 = _to_screen(
			_picture["intercept_position_lm"],
			center,
			light_minute_scale
		)
		draw_arc(
			intercept_position,
			9.0,
			0.0,
			TAU,
			28,
			COLOR_PREDICTION,
			2.0
		)
		draw_line(
			intercept_position + Vector2(-5.0, 0.0),
			intercept_position + Vector2(5.0, 0.0),
			COLOR_PREDICTION,
			1.5
		)
		draw_line(
			intercept_position + Vector2(0.0, -5.0),
			intercept_position + Vector2(0.0, 5.0),
			COLOR_PREDICTION,
			1.5
		)

	if not ghost_track.is_empty():
		var uncertainty_radius: float = maxf(
			4.0,
			ghost_track["uncertainty_light_minutes"] * light_minute_scale
		)
		draw_arc(
			ghost_position,
			7.0,
			0.0,
			TAU,
			28,
			Color(COLOR_GHOST, 0.65),
			1.5
		)
		_draw_dashed_line(ghost_position, predicted_position, COLOR_GHOST)
		draw_arc(
			predicted_position,
			uncertainty_radius,
			0.0,
			TAU,
			36,
			COLOR_PREDICTION,
			1.2
		)
		draw_line(
			predicted_position + Vector2(-5.0, 0.0),
			predicted_position + Vector2(5.0, 0.0),
			COLOR_PREDICTION,
			1.5
		)
		draw_line(
			predicted_position + Vector2(0.0, -5.0),
			predicted_position + Vector2(0.0, 5.0),
			COLOR_PREDICTION,
			1.5
		)
		obstacle_rects.append(Rect2(ghost_position - Vector2(8.0, 8.0), Vector2(16.0, 16.0)))
		label_requests.append({
			"anchor": ghost_position,
			"text": "GHOST",
			"font_size": 10,
			"color": COLOR_GHOST,
			"priority": 70,
			"radius": 10.0,
			"preferred_dir": Vector2(0.0, -1.0)
		})
		_hover_targets.append({
			"position": ghost_position,
			"hit_radius": 20.0,
			"contact_id": "ghost",
			"title": "ANOMALOUS GHOST",
			"accent": COLOR_GHOST,
			"lines": [
				"Transponder: NONE  ·  Origin: Unknown",
				"Signature: Flickering gravity-wedge near gas giant",
				"Range: %.1f lm  ·  Signal age: 06:00" % ghost_track["range_light_minutes"],
				"Predicted uncertainty: ±%.2f lm" % ghost_track["uncertainty_light_minutes"]
			]
		})

	if not destroyer_track.is_empty():
		var defeated: bool = _picture.get("forward_wing_defeated", false)
		var destroyer_color: Color = COLOR_MUTED if defeated else COLOR_ENEMY
		draw_circle(destroyer_position, 5.0, destroyer_color)
		obstacle_rects.append(Rect2(destroyer_position - Vector2(7.0, 7.0), Vector2(14.0, 14.0)))
		label_requests.append({
			"anchor": destroyer_position,
			"text": "DEFEATED" if defeated else "DESTROYERS",
			"font_size": 10,
			"color": destroyer_color,
			"priority": 85,
			"radius": 8.0,
			"preferred_dir": Vector2(0.0, 1.0)
		})
		_hover_targets.append({
			"position": destroyer_position,
			"hit_radius": 20.0,
			"contact_id": "destroyers",
			"title": "FORWARD DESTROYER WING" + ("  [DEFEATED]" if defeated else ""),
			"accent": destroyer_color,
			"lines": [
				"Transponder: OFF / SPOOFED  ·  Origin: Unidentified Raider",
				"Composition: 2x Destroyers (DD) — Forward Flanking Wing",
				"Range: %.1f lm  ·  Signal age: 02:00" % destroyer_track["range_light_minutes"],
				(
					"Status: NEUTRALIZED BY RANS GALLANT (Enemy jamming -1)"
					if defeated
					else "Status: ACTIVE HOSTILE — EW & flanking threat"
				)
			]
		})

	var cruiser_track: Dictionary = tracks.get("cruisers", {})
	if not cruiser_track.is_empty():
		var cruiser_state_name: String = _picture.get("cruiser_group_state", "ACTIVE")
		var cruisers_gone: bool = cruiser_state_name == "HYPERED_OUT"
		var cruisers_neutral: bool = _picture.get("cruisers_neutralized", false)
		var cruiser_position: Vector2 = _to_screen(
			cruiser_track["ghost_position_lm"],
			center,
			light_minute_scale
		)
		var is_sf_cruiser: bool = bool(_picture.get("is_operation_starfall", false))
		var is_gt_cruiser: bool = bool(_picture.get("is_ghost_trail", false))
		var gt_unmasked: bool = bool(_picture.get("gamma_unmasked", false))
		var disguised_civilian: bool = is_gt_cruiser and not gt_unmasked
		var cruiser_color: Color = (
			Color(0.95, 0.78, 0.34) if disguised_civilian
			else (COLOR_MUTED if cruisers_neutral else COLOR_ENEMY)
		)
		if disguised_civilian:
			draw_rect(Rect2(cruiser_position - Vector2(5.5, 5.5), Vector2(11.0, 11.0)), cruiser_color, false, 1.8)
			draw_circle(cruiser_position, 3.2, cruiser_color)
		elif not cruisers_gone:
			draw_circle(cruiser_position, 6.0, cruiser_color)
		else:
			draw_arc(cruiser_position, 6.0, 0.0, TAU, 20, COLOR_MUTED, 1.5)
		if _picture.get("energy_weapons_firing", false) and not cruisers_neutral:
			draw_line(task_group, cruiser_position, Color(0.45, 0.95, 1.0, 0.9), 2.2)
		obstacle_rects.append(Rect2(cruiser_position - Vector2(8.0, 8.0), Vector2(16.0, 16.0)))
		var base_c_name: String = (
			"ANVIL STATION" if is_sf_cruiser
			else (("VHN Q-SHIP" if gt_unmasked else "CONVOY GAMMA") if is_gt_cruiser else "CRUISERS")
		)
		var cruiser_label: String = (
			"%s [%s]" % [base_c_name, cruiser_state_name]
			if cruiser_state_name != "ACTIVE"
			else base_c_name
		)
		label_requests.append({
			"anchor": cruiser_position,
			"text": cruiser_label,
			"font_size": 10,
			"color": cruiser_color,
			"priority": 80,
			"radius": 9.0,
			"preferred_dir": Vector2(0.0, 1.0)
		})
		var intel_ok: bool = _picture.get("intel_captured", false)
		_hover_targets.append({
			"position": cruiser_position,
			"hit_radius": 20.0,
			"contact_id": "cruisers",
			"title": (
				"VAELOR HEGEMONY CRUISERS  [%s]" % cruiser_state_name
				if intel_ok
				else "HOSTILE MISSILE CRUISERS  [%s]" % cruiser_state_name
			),
			"accent": cruiser_color,
			"lines": [
				(
					"IFF: The Vaelor Hegemony (Captured Nav-Cores)  ·  3rd Raider Sqdn"
					if intel_ok
					else "Transponder: OFF  ·  Origin: Unidentified Raider"
				),
				(
					"Ships: VHCS Iron Talon & VHCS Black Spire (2x Battlecruisers)"
					if intel_ok
					else "Composition: 2x Light Battlecruisers — Salvo Group"
				),
				"Live range: %.2f lm  ·  Signal age: 08:00" % _picture.get("cruiser_live_range_lm", 8.0),
				"Integrity: Hull %.0f%%  ·  Sidewalls %.0f%%" % [
					_picture.get("cruiser_group_hull_hp", 100.0),
					_picture.get("cruiser_group_sidewall_hp", 100.0)
				]
			]
		})

	# Target Lock Reticle around the currently designated contact (including per-wave INBOUND missile salvos!)
	if not _selected_contact_id.is_empty():
		for ht in _hover_targets:
			var h_cid: String = str(ht.get("contact_id", ""))
			var is_match: bool = (h_cid == _selected_contact_id) or (
				_selected_contact_id == "inbound_salvo" and h_cid.begins_with("inbound_salvo")
			)
			if is_match:
				var lock_pos: Vector2 = ht["position"]
				var lock_col: Color = COLOR_GHOST if _selected_contact_id == "ghost" else COLOR_PREDICTION
				_draw_dashed_line(task_group, lock_pos, Color(lock_col, 0.25))
				_draw_target_lock_reticle(
					lock_pos,
					15.0,
					lock_col,
					"CM LOCK" if _selected_contact_id.begins_with("inbound_salvo") else "LOCK"
				)
				break

	if _picture.get("caledon_orbit_active", false):
		draw_line(task_group, planet_position, COLOR_FRIENDLY, 2.2)
		var orbit_eta: float = _picture.get("caledon_orbit_eta_seconds", 0.0)
		var mid_orbit: Vector2 = (task_group + planet_position) * 0.5
		label_requests.append({
			"anchor": mid_orbit,
			"text": "CALEDON ORBIT  ·  ETA %02d:%02d" % [int(orbit_eta) / 60, int(orbit_eta) % 60],
			"font_size": 10,
			"color": COLOR_FRIENDLY,
			"priority": 92,
			"radius": 6.0,
			"preferred_dir": Vector2(0.0, -1.0)
		})

	# Ghost Trail (Mission 02B) civilian & neutral KSDF convoy markers on the Holotank
	if bool(_picture.get("is_ghost_trail", false)):
		for cid in ["convoy_alpha", "convoy_beta"]:
			if tracks.has(cid):
				var c_trk: Dictionary = tracks[cid]
				var c_pos: Vector2 = _to_screen(c_trk["predicted_position_lm"], center, light_minute_scale)
				var is_ksdf: bool = (cid == "convoy_beta")
				var c_col: Color = Color(0.32, 0.94, 0.84) if is_ksdf else Color(0.95, 0.78, 0.34)
				var scanned: bool = bool(_picture.get("convoy_beta_scanned" if is_ksdf else "convoy_alpha_scanned", false))
				draw_rect(Rect2(c_pos - Vector2(5.5, 5.5), Vector2(11.0, 11.0)), c_col, false, 1.8)
				draw_circle(c_pos, 3.2, c_col)
				obstacle_rects.append(Rect2(c_pos - Vector2(8.0, 8.0), Vector2(16.0, 16.0)))
				var lbl_c: String = (
					("CONVOY BETA [KSDF]" if scanned else "CONVOY BETA")
					if is_ksdf
					else ("CONVOY ALPHA [CIV]" if scanned else "CONVOY ALPHA")
				)
				label_requests.append({
					"anchor": c_pos,
					"text": lbl_c,
					"font_size": 9,
					"color": c_col,
					"priority": 74,
					"radius": 9.0,
					"preferred_dir": Vector2(0.0, -1.0)
				})
				_hover_targets.append({
					"position": c_pos,
					"hit_radius": 14.0,
					"contact_id": cid,
					"title": c_trk["title"],
					"accent": c_col,
					"lines": [c_trk["note"]]
				})

	var is_starfall_pic: bool = bool(_picture.get("is_operation_starfall", false))
	var is_gt_pic: bool = bool(_picture.get("is_ghost_trail", false))
	var planet_fill: Color = Color(0.46, 0.24, 0.20) if is_starfall_pic else (Color(0.24, 0.44, 0.38) if is_gt_pic else Color(0.15, 0.34, 0.54))
	var planet_ring: Color = Color(0.92, 0.45, 0.32) if is_starfall_pic else (Color(0.46, 0.84, 0.72) if is_gt_pic else Color(0.35, 0.65, 0.9))
	var planet_label_text: String = "TARSIS IV (BASTION)" if is_starfall_pic else ("NEW GENEVA II (CONCORD)" if is_gt_pic else "CALEDON PRIME")
	draw_circle(planet_position, 13.0, planet_fill)
	draw_arc(planet_position, 18.0, 0.0, TAU, 40, planet_ring, 1.0)
	obstacle_rects.append(Rect2(planet_position - Vector2(18.0, 18.0), Vector2(36.0, 36.0)))
	label_requests.append({
		"anchor": planet_position,
		"text": planet_label_text,
		"font_size": 10,
		"color": Color(0.95, 0.66, 0.56) if is_starfall_pic else Color(0.62, 0.78, 0.92),
		"priority": 60,
		"radius": 20.0,
		"preferred_dir": Vector2(0.0, -1.0)
	})
	_hover_targets.append({
		"position": planet_position,
		"hit_radius": 24.0,
		"title": planet_label_text,
		"accent": Color(0.95, 0.58, 0.46) if is_starfall_pic else Color(0.62, 0.78, 0.92),
		"lines": (
			[
				"Jurisdiction: Vaelor Hegemony Frontier Garrison (Tarsis Reach)",
				"Orbital Target: Depot 09 (Anvil Station) + docked VHN Hammerfall",
				"Objective: Destroy Anvil Station and Hyper Out intact"
			]
			if is_starfall_pic
			else [
				"Jurisdiction: Allied Independent Republic (Caledon System)",
				"Range: 10.0 lm from Task Group 14.2",
				"Objective: Escort diplomatic envoy aboard RANS Warspite"
			]
		)
	})

	_draw_hyper_limit_boundary(center, light_minute_scale)
	_draw_intercept_options(center, light_minute_scale, label_requests, obstacle_rects)
	_draw_smart_labels(label_requests, obstacle_rects)


func _draw_hyper_limit_boundary(center: Vector2, light_minute_scale: float) -> void:
	var hyper_active: bool = _picture.get("hyper_out_active", false)
	var show_hyper: bool = _show_intercept_preview or hyper_active or _highlighted_intercept_id == "HYPER_OUT"
	if not show_hyper:
		return
	var limit_x_lm: float = _picture.get("hyper_limit_x_lm", -2.5)
	var limit_screen_x: float = _to_screen(Vector2(limit_x_lm, 0.0), center, light_minute_scale).x
	var clamped_x: float = clampf(limit_screen_x, 12.0, size.x - 12.0)
	var border_color: Color = Color(COLOR_PREDICTION, 0.85 if hyper_active else 0.45)
	_draw_dashed_line(Vector2(clamped_x, 12.0), Vector2(clamped_x, size.y - 12.0), border_color)
	draw_string(
		ThemeDB.fallback_font,
		Vector2(clamped_x + 6.0, 24.0),
		"HYPER-LIMIT",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		10,
		border_color
	)
	var target_pt: Vector2 = Vector2(clamped_x, center.y)
	if hyper_active or _highlighted_intercept_id == "HYPER_OUT":
		draw_line(center, target_pt, border_color, 2.2)
		if hyper_active:
			var hyper_eta: float = _picture.get("hyper_eta_seconds", 0.0)
			var mid_pt: Vector2 = (center + target_pt) * 0.5
			var eta_label: String = "HYPER OUT  ·  ETA %02d:%02d" % [
				int(hyper_eta) / 60,
				int(hyper_eta) % 60
			]
			draw_string(
				ThemeDB.fallback_font,
				mid_pt + Vector2(-58.0, -8.0),
				eta_label,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1.0,
				10,
				border_color
			)
	else:
		_draw_dashed_line(center, target_pt, Color(COLOR_PREDICTION, 0.35))


func _draw_intercept_options(
	center: Vector2,
	light_minute_scale: float,
	label_requests: Array[Dictionary],
	obstacle_rects: Array[Rect2]
) -> void:
	var options: Array = _picture.get("intercept_options", [])
	if options.is_empty():
		return
	var hovered_contact: String = ""
	if _hover_active:
		var ht: Dictionary = _find_hovered_target(_hover_pos)
		hovered_contact = ht.get("contact_id", "")
	var show_plots_for_enemy: bool = (
		_show_intercept_preview
		or hovered_contact == "cruisers"
		or hovered_contact == "destroyers"
		or _selected_contact_id.begins_with("body:")
		or hovered_contact.begins_with("body:")
	)

	# Draw probable enemy courses (accounting for light-speed signal lag!) when hovering an enemy or in ASTROGATOR
	var probable_map: Dictionary = _picture.get("enemy_probable_courses", {})
	var show_enemy_id: String = (
		hovered_contact if (hovered_contact == "cruisers" or hovered_contact == "destroyers")
		else ("cruisers" if _show_intercept_preview else "")
	)
	if not show_enemy_id.is_empty() and probable_map.has(show_enemy_id):
		var enemy_courses: Array = probable_map[show_enemy_id]
		if not enemy_courses.is_empty():
			for ec in enemy_courses:
				var e_pts: Array = ec.get("points_lm", [])
				if e_pts.size() < 2:
					continue
				var screen_pts: PackedVector2Array = PackedVector2Array()
				for pt in e_pts:
					screen_pts.append(_to_screen(pt, center, light_minute_scale))
				draw_polyline(screen_pts, Color(1.0, 0.52, 0.28, 0.85), 2.2, true)
				var tip: Vector2 = screen_pts[screen_pts.size() - 1]
				var before_tip: Vector2 = screen_pts[screen_pts.size() - 2]
				var e_dir: Vector2 = (tip - before_tip).normalized()
				if e_dir.length_squared() > 0.01:
					var e_side: Vector2 = Vector2(-e_dir.y, e_dir.x)
					draw_colored_polygon(
						PackedVector2Array([tip, tip - e_dir * 8.5 + e_side * 4.2, tip - e_dir * 8.5 - e_side * 4.2]),
						Color(1.0, 0.58, 0.30, 0.95)
					)
			# Automatic 2.8x Tactical Zoom Magnifier Inset (zero cursor jitter!) when hovering an enemy contact
			if hovered_contact == "cruisers" or hovered_contact == "destroyers":
				_draw_enemy_course_zoom_inset(show_enemy_id, enemy_courses)

	var active_course_id: String = _picture.get("intercept_course", "NONE")
	if not show_plots_for_enemy and active_course_id == "NONE":
		return

	for opt in options:
		var opt_id: String = opt["id"]
		var is_selected: bool = opt.get("selected", false)
		var is_highlighted: bool = (opt_id == _highlighted_intercept_id)
		if not show_plots_for_enemy and not is_selected:
			continue
		if opt_id == "HYPER_OUT" and not is_selected and not is_highlighted:
			continue

		var base_color: Color = COLOR_MUTED
		if opt_id == "FLANK_INTERCEPT":
			base_color = COLOR_ALERT
		elif opt_id == "BROADSIDE_CLOSURE":
			base_color = COLOR_GHOST
		elif opt_id == "HOLD_COURSE" or opt_id == "ORBIT_CALEDON":
			base_color = COLOR_FRIENDLY

		var alpha: float = 0.92 if (is_selected or is_highlighted) else 0.48
		var line_color: Color = Color(base_color, alpha)
		var waypoints: Array = opt["waypoints_lm"]
		var screen_pts: Array[Vector2] = []
		for pt in waypoints:
			screen_pts.append(_to_screen(pt, center, light_minute_scale))

		for idx in range(screen_pts.size() - 1):
			if is_selected or is_highlighted:
				draw_line(screen_pts[idx], screen_pts[idx + 1], line_color, 2.2)
			else:
				_draw_dashed_line(screen_pts[idx], screen_pts[idx + 1], line_color)

		var end_pt: Vector2 = screen_pts[screen_pts.size() - 1]
		draw_arc(end_pt, 6.0 if is_selected else 4.5, 0.0, TAU, 20, line_color, 1.8)
		obstacle_rects.append(Rect2(end_pt - Vector2(7.0, 7.0), Vector2(14.0, 14.0)))
		var eta_sec: float = opt["eta_seconds"]
		var eta_str: String = "%02d:%02d" % [int(eta_sec) / 60, int(eta_sec) % 60]
		var tag: String = (
			"%s  ·  ETA %s" % [opt["short_label"], eta_str]
			if is_selected
			else opt["short_label"]
		)
		label_requests.append({
			"anchor": end_pt,
			"text": tag,
			"font_size": 9,
			"color": line_color,
			"priority": 88 if is_selected else 55,
			"radius": 9.0,
			"preferred_dir": Vector2(0.0, -1.0) if opt_id != "HOLD_COURSE" else Vector2(-0.5, 1.0)
		})
		if is_selected and screen_pts.size() >= 2:
			var mid_idx: int = screen_pts.size() / 2
			var mid_anchor: Vector2 = (screen_pts[mid_idx - 1] + screen_pts[mid_idx]) * 0.5
			label_requests.append({
				"anchor": mid_anchor,
				"text": "INTERCEPT ETA " + eta_str,
				"font_size": 9,
				"color": line_color,
				"priority": 90,
				"radius": 6.0,
				"preferred_dir": Vector2(0.0, -1.0)
			})
		_hover_targets.append({
			"position": end_pt,
			"hit_radius": 18.0,
			"intercept_course": opt["course"],
			"title": opt["title"] + ("  [ACTIVE]" if is_selected else ""),
			"accent": base_color,
			"lines": [
				"Time to intercept: " + eta_str,
				opt["tradeoff"],
				"Click marker or use Astrogator station to execute (60s delay)."
			]
		})


func _draw_smart_labels(
	requests: Array[Dictionary],
	obstacle_rects: Array[Rect2]
) -> void:
	requests.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return a["priority"] > b["priority"]
	)
	var occupied: Array[Rect2] = obstacle_rects.duplicate()
	var font: Font = ThemeDB.fallback_font
	var bounds: Rect2 = Rect2(Vector2(6.0, 6.0), Vector2(maxf(20.0, size.x - 12.0), maxf(20.0, size.y - 12.0)))
	var directions: Array[Vector2] = [
		Vector2(0.0, -1.0),
		Vector2(0.0, 1.0),
		Vector2(1.0, -0.7),
		Vector2(1.0, 0.7),
		Vector2(-1.0, -0.7),
		Vector2(-1.0, 0.7),
		Vector2(1.0, 0.0),
		Vector2(-1.0, 0.0)
	]

	for req in requests:
		var anchor: Vector2 = req["anchor"]
		var text: String = req["text"]
		var font_size: int = req["font_size"]
		var color: Color = req["color"]
		var radius: float = req["radius"]
		var preferred_dir: Vector2 = req.get("preferred_dir", Vector2(0.0, -1.0))
		var text_size: Vector2 = font.get_string_size(
			text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			font_size
		)
		var box_size: Vector2 = Vector2(text_size.x + 8.0, float(font_size) + 6.0)

		var ordered_dirs: Array[Vector2] = [preferred_dir.normalized()]
		for dir in directions:
			ordered_dirs.append(dir.normalized())

		var best_rect: Rect2 = Rect2(anchor, box_size)
		var best_score: float = INF
		var placed_cleanly: bool = false

		for dist_offset in [6.0, 20.0, 38.0, 58.0, 80.0]:
			for dir in ordered_dirs:
				var center_pos: Vector2 = anchor + dir * (radius + dist_offset + box_size.y * 0.5)
				var candidate: Rect2 = Rect2(center_pos - box_size * 0.5, box_size)
				candidate.position.x = clampf(
					candidate.position.x,
					bounds.position.x,
					maxf(bounds.position.x, bounds.end.x - box_size.x)
				)
				candidate.position.y = clampf(
					candidate.position.y,
					bounds.position.y,
					maxf(bounds.position.y, bounds.end.y - box_size.y)
				)
				var overlap_area: float = _total_overlap_area(candidate, occupied)
				if overlap_area <= 0.0:
					best_rect = candidate
					placed_cleanly = true
					break
				var dist_penalty: float = candidate.get_center().distance_to(anchor) * 0.05
				var score: float = overlap_area + dist_penalty
				if score < best_score:
					best_score = score
					best_rect = candidate
			if placed_cleanly:
				break

		occupied.append(best_rect.grow(2.0))
		var label_center: Vector2 = best_rect.get_center()
		var anchor_distance: float = label_center.distance_to(anchor)
		if anchor_distance > radius + box_size.y * 0.75 + 8.0:
			var to_label: Vector2 = (label_center - anchor).normalized()
			var line_start: Vector2 = anchor + to_label * radius
			var line_end: Vector2 = Vector2(
				clampf(anchor.x, best_rect.position.x, best_rect.end.x),
				clampf(anchor.y, best_rect.position.y, best_rect.end.y)
			)
			draw_line(line_start, line_end, Color(color, 0.45), 1.0)

		draw_rect(best_rect, Color(0.012, 0.025, 0.047, 0.78), true)
		draw_string(
			font,
			Vector2(best_rect.position.x + 4.0, best_rect.position.y + float(font_size) + 1.0),
			text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			font_size,
			color
		)


func _find_hovered_target(pos: Vector2, clickable_only: bool = false) -> Dictionary:
	var best_target: Dictionary = {}
	var best_dist: float = INF
	for target in _hover_targets:
		if clickable_only and not target.has("contact_id") and not target.has("intercept_course"):
			continue
		var dist: float = pos.distance_to(target["position"])
		if dist <= target["hit_radius"] and dist < best_dist:
			best_dist = dist
			best_target = target
	return best_target


func _draw_hover_tooltip() -> void:
	var target: Dictionary = _find_hovered_target(_hover_pos)
	if target.is_empty():
		return

	var accent: Color = target["accent"]
	draw_arc(
		target["position"],
		target["hit_radius"] * 0.72,
		0.0,
		TAU,
		28,
		Color(accent, 0.85),
		1.5
	)

	var font: Font = ThemeDB.fallback_font
	var title: String = target["title"]
	var lines: Array = target["lines"]
	var title_size: int = 12
	var body_size: int = 10
	var padding: float = 10.0
	var line_gap: float = 15.0

	var max_width: float = font.get_string_size(
		title,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		title_size
	).x
	for line in lines:
		var w: float = font.get_string_size(
			line,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			body_size
		).x
		if w > max_width:
			max_width = w

	var box_size: Vector2 = Vector2(
		max_width + padding * 2.0,
		padding * 2.0 + 18.0 + float(lines.size()) * line_gap
	)
	var box_pos: Vector2 = _hover_pos + Vector2(16.0, 14.0)
	if box_pos.x + box_size.x > size.x - 8.0:
		box_pos.x = _hover_pos.x - box_size.x - 16.0
	if box_pos.y + box_size.y > size.y - 8.0:
		box_pos.y = _hover_pos.y - box_size.y - 14.0
	box_pos.x = clampf(box_pos.x, 8.0, maxf(8.0, size.x - box_size.x - 8.0))
	box_pos.y = clampf(box_pos.y, 8.0, maxf(8.0, size.y - box_size.y - 8.0))

	var card_rect: Rect2 = Rect2(box_pos, box_size)
	draw_rect(card_rect, Color(0.018, 0.04, 0.072, 0.94), true)
	draw_rect(card_rect, accent, false, 1.5)

	var y: float = box_pos.y + padding + float(title_size)
	draw_string(
		font,
		Vector2(box_pos.x + padding, y),
		title,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		title_size,
		accent
	)
	y += 6.0
	draw_line(
		Vector2(box_pos.x + padding, y),
		Vector2(box_pos.x + box_size.x - padding, y),
		Color(accent, 0.35),
		1.0
	)
	y += 14.0
	for line in lines:
		draw_string(
			font,
			Vector2(box_pos.x + padding, y),
			line,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			body_size,
			COLOR_TEXT
		)
		y += line_gap


func _total_overlap_area(candidate: Rect2, occupied: Array[Rect2]) -> float:
	var total: float = 0.0
	for rect in occupied:
		if candidate.intersects(rect):
			var overlap: Rect2 = candidate.intersection(rect)
			total += overlap.size.x * overlap.size.y
	return total


func _draw_generic_combat_picture() -> void:
	var center: Vector2 = _get_tactical_center()
	var lm_scale: float = minf(size.x * 0.052, size.y * 0.13) * _zoom_factor
	var font: Font = ThemeDB.fallback_font
	var label_requests: Array[Dictionary] = []
	var obstacle_rects: Array[Rect2] = []

	# 1. Exact original flagship flight vector (white), thrust vector & amber plume, directional chevron, sidewall arc
	var flag_info: Dictionary = _picture.get("flagship", {})
	_draw_missile_range_ring(
		center,
		float(flag_info.get("strike_range_lm", 7.5)),
		lm_scale,
		COLOR_FRIENDLY
	)
	var vel_c: Vector2 = flag_info.get("velocity_c", Vector2.ZERO)
	var speed_c: float = float(flag_info.get("speed_c", 0.0))
	var accel_vec: Vector2 = flag_info.get("accel_vec", Vector2.ZERO)
	var accel_mps2: float = float(flag_info.get("accel_mps2", 0.0))
	var vel_dir: Vector2 = Vector2.RIGHT
	if speed_c > 1.0e-6:
		vel_dir = Vector2(vel_c.x, -vel_c.y).normalized()
	var thrust_dir: Vector2 = vel_dir
	var is_thrusting: bool = accel_mps2 > 500.0 and accel_vec.length_squared() > 1.0
	var thrust_ratio: float = clampf(accel_mps2 / 28000.0, 0.25, 1.0)
	if is_thrusting:
		thrust_dir = Vector2(accel_vec.x, -accel_vec.y).normalized()

	# Bright white Velocity Vector arrow
	if speed_c > 1.0e-6:
		var vel_side: Vector2 = Vector2(-vel_dir.y, vel_dir.x)
		var vector_len: float = clampf(44.0 + speed_c * 2400.0, 44.0, 92.0)
		var arrow_tip: Vector2 = center + vel_dir * vector_len
		draw_line(center + vel_dir * 9.0, arrow_tip, Color.WHITE, 2.5)
		draw_colored_polygon(
			PackedVector2Array([
				arrow_tip + vel_dir * 4.0,
				arrow_tip - vel_dir * 8.0 + vel_side * 5.5,
				arrow_tip - vel_dir * 8.0 - vel_side * 5.5
			]),
			Color.WHITE
		)
	else:
		_draw_dashed_line(center + vel_dir * 14.0, center + vel_dir * 42.0, Color(COLOR_FRIENDLY, 0.55))

	# Amber Thrust Vector & Engine Plume (scaled proportionally to thrust ratio)
	var ship_side: Vector2 = Vector2(-thrust_dir.y, thrust_dir.x)
	if is_thrusting:
		var thrust_tip: Vector2 = center + thrust_dir * (16.0 + 18.0 * thrust_ratio)
		draw_line(center + thrust_dir * 9.0, thrust_tip, COLOR_PREDICTION, 2.0)
		var plume_base: Vector2 = center - thrust_dir * 9.0
		var plume_tip: Vector2 = center - thrust_dir * (14.0 + 12.0 * thrust_ratio)
		draw_colored_polygon(
			PackedVector2Array([
				plume_tip,
				plume_base + ship_side * (2.6 + 1.4 * thrust_ratio),
				plume_base - ship_side * (2.6 + 1.4 * thrust_ratio)
			]),
			COLOR_PREDICTION
		)

	# Directional flagship chevron & Sidewall Aspect Arc
	draw_colored_polygon(
		PackedVector2Array([
			center + thrust_dir * 9.5,
			center - thrust_dir * 6.5 + ship_side * 6.0,
			center - thrust_dir * 3.5,
			center - thrust_dir * 6.5 - ship_side * 6.0
		]),
		COLOR_FRIENDLY
	)
	obstacle_rects.append(Rect2(center - Vector2(14.0, 14.0), Vector2(28.0, 28.0)))
	var asp_idx: int = int(flag_info.get("presented_aspect", 0))
	if asp_idx == 1 or asp_idx == 2:
		draw_arc(center, 12.0, -PI * 0.35, PI * 0.35, 20, COLOR_FRIENDLY, 2.5)
	else:
		draw_arc(center, 12.0, -PI * 0.25, PI * 0.25, 14, COLOR_ALERT, 1.8)
	label_requests.append({
		"anchor": center,
		"text": "TG 14.2",
		"font_size": 11,
		"color": COLOR_FRIENDLY,
		"priority": 100,
		"radius": 16.0,
		"preferred_dir": Vector2(-0.4, 1.0)
	})

	# 2. Draw all other units from CombatEngine (unlimited count, IFF-aware, light-delay ghosts)
	for u in _picture.get("units", []):
		var uid: String = str(u.get("unit_id", ""))
		var iff_name: String = str(u.get("iff_name", "UNKNOWN"))
		var status_name: String = str(u.get("status_name", "ACTIVE"))
		if status_name == "DESTROYED" or status_name == "HYPERED_OUT":
			continue
		if bool(u.get("is_flagship", false)):
			continue
		var is_selected: bool = (_selected_contact_id == uid)
		var true_screen: Vector2 = _to_screen(u.get("true_pos_lm", Vector2.ZERO), center, lm_scale)
		var ghost_screen: Vector2 = _to_screen(u.get("ghost_pos_lm", Vector2.ZERO), center, lm_scale)
		var pred_screen: Vector2 = _to_screen(u.get("predicted_pos_lm", Vector2.ZERO), center, lm_scale)
		var unc_px: float = clampf(float(u.get("uncertainty_lm", 0.0)) * lm_scale, 4.0, 90.0)
		var display_name: String = str(u.get("display_name", uid))
		var hull_pct: float = float(u.get("hull_pct", 100.0))

		if iff_name == "FRIENDLY":
			var is_tf_leader: bool = bool(u.get("is_tf_leader", false))
			var tg_id: String = str(u.get("task_group_id", ""))
			var is_allied_tf: bool = is_tf_leader or (not tg_id.is_empty() and tg_id != "TF 14.2")
			var col: Color = Color(0.34, 0.74, 1.0) if is_allied_tf else COLOR_FRIENDLY
			var f_hclass: String = str(u.get("hull_class", ""))
			if str(u.get("follow_leader_id", "")).is_empty() and f_hclass != "STATION":
				_draw_missile_range_ring(
					true_screen,
					float(u.get("strike_range_lm", 0.0)),
					lm_scale,
					col
				)
			if is_tf_leader:
				var is_tf_focused: bool = (_focused_tf_id == uid)
				var tf_vel_c: Vector2 = u.get("velocity_c", Vector2.ZERO)
				var tf_spd: float = tf_vel_c.length()
				var tf_dir: Vector2 = Vector2(tf_vel_c.x, -tf_vel_c.y).normalized() if tf_spd > 1.0e-5 else Vector2.LEFT
				var tf_side: Vector2 = Vector2(-tf_dir.y, tf_dir.x)
				if tf_spd > 1.0e-5:
					var tf_vlen: float = clampf(28.0 + tf_spd * 1800.0, 28.0, 64.0)
					draw_line(true_screen + tf_dir * 8.0, true_screen + tf_dir * tf_vlen, Color(col, 0.85), 1.8)
				if bool(u.get("waypoint_active", false)):
					var tf_wp_s: Vector2 = _to_screen(u.get("waypoint_rel_lm", Vector2.ZERO), center, lm_scale)
					_draw_dashed_line(true_screen, tf_wp_s, Color(col, 0.78))
					var tf_diam: PackedVector2Array = PackedVector2Array([
						tf_wp_s + Vector2(0.0, -6.0),
						tf_wp_s + Vector2(6.0, 0.0),
						tf_wp_s + Vector2(0.0, 6.0),
						tf_wp_s + Vector2(-6.0, 0.0),
						tf_wp_s + Vector2(0.0, -6.0)
					])
					draw_polyline(tf_diam, col, 1.6, true)
					draw_string(font, tf_wp_s + Vector2(9.0, -3.0), "%s NAV" % (tg_id if not tg_id.is_empty() else "TF 14.4"), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, col)
				draw_colored_polygon(
					PackedVector2Array([
						true_screen + tf_dir * 9.0,
						true_screen - tf_dir * 6.0 + tf_side * 5.5,
						true_screen - tf_dir * 3.0,
						true_screen - tf_dir * 6.0 - tf_side * 5.5
					]),
					col
				)
				if is_tf_focused:
					draw_arc(true_screen, 15.0, 0.0, TAU, 28, COLOR_PREDICTION, 2.0)
				obstacle_rects.append(Rect2(true_screen - Vector2(14.0, 14.0), Vector2(28.0, 28.0)))
				var tf_dir_tag: String = str(u.get("tf_directive", "HOLD_SECTOR")).replace("_", " ")
				label_requests.append({
					"anchor": true_screen,
					"text": "%s [%s]%s" % [tg_id if not tg_id.is_empty() else "TF 14.4", tf_dir_tag, " · R-CLICK NAV" if is_tf_focused else ""],
					"font_size": 10,
					"color": COLOR_PREDICTION if is_tf_focused else col,
					"priority": 96 if is_tf_focused else 88,
					"radius": 16.0,
					"preferred_dir": Vector2(0.0, 1.0)
				})
				_hover_targets.append({
					"position": true_screen,
					"hit_radius": 20.0,
					"contact_id": "tf:" + uid,
					"accent": col,
					"title": display_name,
					"lines": [
						"ALLIED TASK FORCE LEADER · Hull %.0f%%" % hull_pct,
						"Directive: %s · Range %.1f lm (Starlance)" % [tf_dir_tag, float(u.get("strike_range_lm", 7.5))],
						"Click (or press F2) to focus for Right-Click Waypoints · F1 returns to Warspite."
					]
				})
			elif f_hclass == "STATION":
				draw_rect(Rect2(true_screen - Vector2(6.0, 6.0), Vector2(12.0, 12.0)), Color(col, 0.30), true)
				draw_rect(Rect2(true_screen - Vector2(6.0, 6.0), Vector2(12.0, 12.0)), col, false, 1.8)
				draw_arc(true_screen, 10.0, 0.0, TAU, 24, Color(col, 0.45), 1.0)
				obstacle_rects.append(Rect2(true_screen - Vector2(10.0, 10.0), Vector2(20.0, 20.0)))
				label_requests.append({
					"anchor": true_screen,
					"text": "%s (%.0f%%)" % [display_name.to_upper(), hull_pct],
					"font_size": 9,
					"color": col,
					"priority": 74,
					"radius": 12.0,
					"preferred_dir": Vector2(-1.0, 0.0)
				})
				_hover_targets.append({
					"position": true_screen,
					"hit_radius": 14.0,
					"accent": col,
					"title": display_name,
					"lines": [
						"FRIENDLY (%s) · Hull %.0f%%" % [f_hclass, hull_pct],
						"P-SW %.0f%% · S-SW %.0f%%" % [float(u.get("port_sw_pct", 0.0)), float(u.get("stbd_sw_pct", 0.0))]
					]
				})
			else:
				var d_pts: PackedVector2Array = PackedVector2Array([
					true_screen + Vector2(0.0, -3.5),
					true_screen + Vector2(3.5, 0.0),
					true_screen + Vector2(0.0, 3.5),
					true_screen + Vector2(-3.5, 0.0)
				])
				draw_colored_polygon(d_pts, Color(col, 0.85))
				_hover_targets.append({
					"position": true_screen,
					"hit_radius": 10.0,
					"accent": col,
					"title": display_name,
					"lines": [
						"FRIENDLY (%s) · Hull %.0f%%" % [f_hclass, hull_pct],
						"P-SW %.0f%% · S-SW %.0f%%" % [float(u.get("port_sw_pct", 0.0)), float(u.get("stbd_sw_pct", 0.0))]
					]
				})
		elif iff_name == "CIVILIAN" or iff_name == "NEUTRAL":
			var c_col: Color = Color(0.95, 0.80, 0.32) if iff_name == "CIVILIAN" else Color(0.32, 0.86, 0.78)
			if is_selected:
				var br_c: float = 12.0
				var bk_c: float = 5.0
				var sel_y: Color = Color(0.98, 0.86, 0.28)
				draw_line(ghost_screen + Vector2(-br_c, -br_c), ghost_screen + Vector2(-br_c + bk_c, -br_c), sel_y, 2.0)
				draw_line(ghost_screen + Vector2(-br_c, -br_c), ghost_screen + Vector2(-br_c, -br_c + bk_c), sel_y, 2.0)
				draw_line(ghost_screen + Vector2(br_c, -br_c), ghost_screen + Vector2(br_c - bk_c, -br_c), sel_y, 2.0)
				draw_line(ghost_screen + Vector2(br_c, -br_c), ghost_screen + Vector2(br_c, -br_c + bk_c), sel_y, 2.0)
				draw_line(ghost_screen + Vector2(-br_c, br_c), ghost_screen + Vector2(-br_c + bk_c, br_c), sel_y, 2.0)
				draw_line(ghost_screen + Vector2(-br_c, br_c), ghost_screen + Vector2(-br_c, br_c - bk_c), sel_y, 2.0)
				draw_line(ghost_screen + Vector2(br_c, br_c), ghost_screen + Vector2(br_c - bk_c, br_c), sel_y, 2.0)
				draw_line(ghost_screen + Vector2(br_c, br_c), ghost_screen + Vector2(br_c, br_c - bk_c), sel_y, 2.0)
			if iff_name == "CIVILIAN":
				draw_rect(Rect2(ghost_screen - Vector2(4.5, 4.5), Vector2(9.0, 9.0)), c_col, false, 1.6)
			else:
				var n_pts: PackedVector2Array = PackedVector2Array([
					ghost_screen + Vector2(0.0, -6.0),
					ghost_screen + Vector2(6.0, 0.0),
					ghost_screen + Vector2(0.0, 6.0),
					ghost_screen + Vector2(-6.0, 0.0)
				])
				draw_polyline(n_pts + PackedVector2Array([n_pts[0]]), c_col, 1.6)
			obstacle_rects.append(Rect2(ghost_screen - Vector2(10.0, 10.0), Vector2(20.0, 20.0)))
			label_requests.append({
				"anchor": ghost_screen,
				"text": display_name.to_upper(),
				"font_size": 9,
				"color": c_col,
				"priority": 78 if is_selected else 65,
				"radius": 11.0,
				"preferred_dir": Vector2(1.0, -0.3)
			})
			_hover_targets.append({
				"position": ghost_screen,
				"hit_radius": 16.0,
				"contact_id": uid,
				"accent": c_col,
				"title": display_name,
				"lines": [
					"IFF: %s · %.1f lm" % [iff_name, float(u.get("distance_lm", 0.0))],
					"Status: %s" % ("SCANNED" if bool(u.get("transponder_scanned", false)) else "UNVERIFIED (ROE)")
				]
			})
		else:
			# HOSTILE unit: Ghost marker + light-delay vector + predictive uncertainty circle + corner brackets
			var h_col: Color = COLOR_ALERT if status_name != "SURRENDERED" else Color(0.95, 0.78, 0.32)
			if ghost_screen.distance_to(pred_screen) > 4.0:
				draw_dashed_line(ghost_screen, pred_screen, Color(COLOR_PREDICTION, 0.45), 1.0, 5.0)
				_draw_dashed_circle(pred_screen, unc_px, Color(COLOR_PREDICTION, 0.28), 1.0, 28)
			if is_selected:
				var br_h: float = 13.0
				var bk_h: float = 5.5
				var sel_hy: Color = Color(0.98, 0.86, 0.28)
				draw_line(ghost_screen + Vector2(-br_h, -br_h), ghost_screen + Vector2(-br_h + bk_h, -br_h), sel_hy, 2.0)
				draw_line(ghost_screen + Vector2(-br_h, -br_h), ghost_screen + Vector2(-br_h, -br_h + bk_h), sel_hy, 2.0)
				draw_line(ghost_screen + Vector2(br_h, -br_h), ghost_screen + Vector2(br_h - bk_h, -br_h), sel_hy, 2.0)
				draw_line(ghost_screen + Vector2(br_h, -br_h), ghost_screen + Vector2(br_h, -br_h + bk_h), sel_hy, 2.0)
				draw_line(ghost_screen + Vector2(-br_h, br_h), ghost_screen + Vector2(-br_h + bk_h, br_h), sel_hy, 2.0)
				draw_line(ghost_screen + Vector2(-br_h, br_h), ghost_screen + Vector2(-br_h, br_h - bk_h), sel_hy, 2.0)
				draw_line(ghost_screen + Vector2(br_h, br_h), ghost_screen + Vector2(br_h - bk_h, br_h), sel_hy, 2.0)
				draw_line(ghost_screen + Vector2(br_h, br_h), ghost_screen + Vector2(br_h, br_h - bk_h), sel_hy, 2.0)
			if str(u.get("hull_class", "")) == "STATION":
				draw_rect(Rect2(ghost_screen - Vector2(6.0, 6.0), Vector2(12.0, 12.0)), Color(h_col, 0.32), true)
				draw_rect(Rect2(ghost_screen - Vector2(6.0, 6.0), Vector2(12.0, 12.0)), h_col, false, 1.8)
			else:
				draw_circle(ghost_screen, 5.2, h_col)
			var tag: String = "%s (%.0f%%)" % [display_name.to_upper(), hull_pct]
			if status_name == "SURRENDERED":
				tag = "%s [SURRENDERED]" % display_name.to_upper()
			obstacle_rects.append(Rect2(ghost_screen - Vector2(10.0, 10.0), Vector2(20.0, 20.0)))
			label_requests.append({
				"anchor": ghost_screen,
				"text": tag,
				"font_size": 9,
				"color": h_col,
				"priority": 85 if is_selected else 72,
				"radius": 12.0,
				"preferred_dir": Vector2(1.0, 0.0)
			})
			_hover_targets.append({
				"position": ghost_screen,
				"hit_radius": 18.0,
				"contact_id": uid,
				"accent": h_col,
				"title": display_name,
				"lines": [
					"HOSTILE (%s) · %.1f lm · Delay %.0fs" % [str(u.get("hull_class", "")), float(u.get("distance_lm", 0.0)), float(u.get("light_delay_s", 0.0))],
					"Hull %.0f%% · P-SW %.0f%% · S-SW %.0f%%" % [hull_pct, float(u.get("port_sw_pct", 0.0)), float(u.get("stbd_sw_pct", 0.0))]
				]
			})

	# 2. Draw all active salvos with live relative coordinates & independent CM LOCK brackets
	for s in _picture.get("salvos", []):
		var sid: String = str(s.get("salvo_id", ""))
		var is_friendly: bool = bool(s.get("is_friendly", false))
		var kind_name: String = str(s.get("kind_name", "STRIKE"))
		var origin_s: Vector2 = _to_screen(s.get("origin_lm", Vector2.ZERO), center, lm_scale)
		var pos_s: Vector2 = _to_screen(s.get("position_lm", Vector2.ZERO), center, lm_scale)
		var tgt_s: Vector2 = _to_screen(s.get("target_lm", Vector2.ZERO), center, lm_scale)
		var active_n: int = int(s.get("active_count", 0))
		var eta_s: float = float(s.get("eta_seconds", 0.0))

		var cm_engaged: bool = bool(s.get("cm_engaged", false))
		var prof_name: String = str(s.get("profile_name", "SPRINT"))
		var is_cold_coast: bool = (prof_name == "COLD COAST")
		var is_tot_s: bool = bool(s.get("is_tot", false))
		var is_feint_s: bool = bool(s.get("is_feint", false))
		var s_col: Color
		if kind_name == "COUNTER_MISSILE":
			s_col = Color(0.95, 0.88, 0.36) if is_friendly else Color(1.0, 0.62, 0.25)
		elif not is_friendly and cm_engaged:
			s_col = Color(0.38, 0.88, 0.72) # Cyan-green tint: Counter-Missiles already intercepting this wave!
		elif is_cold_coast:
			s_col = Color(0.55, 0.82, 1.0) if is_friendly else Color(1.0, 0.45, 0.20)
		else:
			s_col = COLOR_FRIENDLY if is_friendly else COLOR_ALERT

		if is_cold_coast and not bool(s.get("revealed_terminal", true)):
			draw_dashed_line(origin_s, pos_s, Color(s_col, 0.50), 1.4, 6.0)
		else:
			draw_line(origin_s, pos_s, Color(s_col, 0.72 if not is_friendly else 0.55), 2.0 if (not is_friendly and not cm_engaged) else 1.5)
		draw_dashed_line(pos_s, tgt_s, Color(s_col, 0.50 if not is_friendly else 0.35), 1.3 if not is_friendly else 1.0, 5.0)
		var dir_v: Vector2 = (tgt_s - pos_s).normalized()
		if dir_v.length_squared() < 0.01:
			dir_v = Vector2.RIGHT
		_draw_missile_chevron(pos_s, dir_v, s_col)

		var salvo_cid: String = "salvo:" + sid
		var extra_badges: String = ""
		if is_cold_coast:
			extra_badges += " [COLD]"
		if is_tot_s:
			extra_badges += " [ToT]"
		if not is_friendly and (is_feint_s or active_n <= 2) and kind_name == "STRIKE":
			extra_badges += " [LIGHT]"
		var label_txt: String
		if kind_name == "COUNTER_MISSILE":
			label_txt = "CM ×%d" % active_n
		elif is_friendly:
			label_txt = "STRIKE ×%d%s" % [active_n, extra_badges]
		elif cm_engaged:
			label_txt = "INBOUND ×%d%s [CM INBOUND]" % [active_n, extra_badges]
		else:
			label_txt = "INBOUND ×%d%s [UNENGAGED]" % [active_n, extra_badges]
		# Crisp CM LOCK bracket centered strictly on live salvo centroid (never drifts!)
		var is_cm_locked: bool = (_selected_contact_id == salvo_cid and not is_friendly and kind_name == "STRIKE")
		if is_cm_locked:
			var br: float = 11.0
			var bk: float = 4.5
			var bc: Color = Color(0.98, 0.86, 0.28)
			draw_line(pos_s + Vector2(-br, -br), pos_s + Vector2(-br + bk, -br), bc, 1.8)
			draw_line(pos_s + Vector2(-br, -br), pos_s + Vector2(-br, -br + bk), bc, 1.8)
			draw_line(pos_s + Vector2(br, -br), pos_s + Vector2(br - bk, -br), bc, 1.8)
			draw_line(pos_s + Vector2(br, -br), pos_s + Vector2(br, -br + bk), bc, 1.8)
			draw_line(pos_s + Vector2(-br, br), pos_s + Vector2(-br + bk, br), bc, 1.8)
			draw_line(pos_s + Vector2(-br, br), pos_s + Vector2(-br, br - bk), bc, 1.8)
			draw_line(pos_s + Vector2(br, br), pos_s + Vector2(br - bk, br), bc, 1.8)
			draw_line(pos_s + Vector2(br, br), pos_s + Vector2(br, br - bk), bc, 1.8)
			label_txt = "CM LOCK ×%d · ETA %02d:%02d%s" % [active_n, int(eta_s) / 60, int(eta_s) % 60, " [CM INBOUND]" if cm_engaged else ""]
		label_requests.append({
			"anchor": pos_s,
			"text": label_txt,
			"font_size": 8,
			"color": Color(0.98, 0.86, 0.28) if is_cm_locked else s_col,
			"priority": 92 if is_cm_locked else (82 if (not is_friendly and not cm_engaged) else 66),
			"radius": 10.0,
			"preferred_dir": Vector2(0.0, -1.0)
		})

		_hover_targets.append({
			"position": pos_s,
			"hit_radius": 15.0,
			"contact_id": salvo_cid,
			"accent": s_col,
			"title": "%s (%s)" % [label_txt, sid],
			"lines": [
				"Target: %s · ETA %02d:%02d" % [str(s.get("target_unit_id", "")), int(eta_s) / 60, int(eta_s) % 60],
				"Click to lock Counter-Missile fire control" if (not is_friendly and kind_name == "STRIKE") else "Active ordnance track"
			]
		})

	# 3. Close-range Energy Weapon Laser Beams (visible on Holotank — zero invisible damage!)
	for bm in _picture.get("energy_beams", []):
		var b_from: Vector2 = _to_screen(bm.get("from_lm", Vector2.ZERO), center, lm_scale)
		var b_to: Vector2 = _to_screen(bm.get("to_lm", Vector2.ZERO), center, lm_scale)
		var b_col: Color = Color(0.32, 0.92, 1.0, 0.92) if bool(bm.get("is_friendly", false)) else Color(1.0, 0.28, 0.22, 0.95)
		draw_line(b_from, b_to, Color(b_col, 0.35), 5.0)
		draw_line(b_from, b_to, b_col, 2.0)

	# 4. Reuse exact original Intercept Options (curves, ETA labels, click targets) & Smart Labels!
	_draw_intercept_options(center, lm_scale, label_requests, obstacle_rects)
	_draw_smart_labels(label_requests, obstacle_rects)


func _draw_missile_chevron(
	pos: Vector2,
	direction: Vector2,
	color: Color
) -> void:
	var side: Vector2 = Vector2(-direction.y, direction.x)
	var tip: Vector2 = pos + direction * 6.5
	var left_wing: Vector2 = pos - direction * 4.5 + side * 4.0
	var tail: Vector2 = pos - direction * 2.0
	var right_wing: Vector2 = pos - direction * 4.5 - side * 4.0
	draw_colored_polygon(
		PackedVector2Array([tip, left_wing, tail, right_wing]),
		color
	)


func _draw_dashed_line(start: Vector2, finish: Vector2, color: Color) -> void:
	var line: Vector2 = finish - start
	var line_length: float = line.length()
	if line_length <= 0.0:
		return
	var direction: Vector2 = line / line_length
	var cursor: float = 0.0
	while cursor < line_length:
		var dash_end: float = minf(cursor + 5.0, line_length)
		draw_line(
			start + direction * cursor,
			start + direction * dash_end,
			color,
			1.5
		)
		cursor += 10.0


func _draw_enemy_course_zoom_inset(enemy_id: String, enemy_courses: Array) -> void:
	if enemy_courses.is_empty():
		return
	var first_pts: Array = enemy_courses[0].get("points_lm", [])
	if first_pts.is_empty():
		return
	var origin_lm: Vector2 = first_pts[0]
	var box_rect: Rect2 = Rect2(Vector2(14.0, 14.0), Vector2(310.0, 215.0))
	draw_rect(box_rect, Color(0.015, 0.032, 0.058, 0.94), true)
	draw_rect(box_rect, Color(COLOR_ENEMY, 0.85), false, 1.5)

	var title_txt: String = (
		"ZOOM 2.8x · CRUISERS PROBABLE COURSES (8m LAG)"
		if enemy_id == "cruisers"
		else "ZOOM 2.8x · DESTROYERS PROBABLE COURSES (2m LAG)"
	)
	draw_string(
		ThemeDB.fallback_font,
		box_rect.position + Vector2(10.0, 18.0),
		title_txt,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		10,
		COLOR_PREDICTION
	)

	var inset_center: Vector2 = box_rect.position + Vector2(box_rect.size.x * 0.52, box_rect.size.y * 0.56)
	var zoom_scale: float = 42.0 # pixels per light-minute (~2.8x main holotank)
	for ring_lm in [0.5, 1.0, 1.5]:
		draw_arc(inset_center, ring_lm * zoom_scale, 0.0, TAU, 36, Color(COLOR_PANEL_EDGE, 0.55), 1.0)
	draw_string(
		ThemeDB.fallback_font,
		inset_center + Vector2(1.0 * zoom_scale + 4.0, -3.0),
		"1 lm",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		9,
		COLOR_MUTED
	)

	# Direction indicator back toward Task Group 14.2
	var to_tg: Vector2 = (-origin_lm).normalized() if origin_lm.length_squared() > 0.01 else Vector2.LEFT
	var tg_dir_screen: Vector2 = Vector2(to_tg.x, -to_tg.y)
	var tg_arrow_pt: Vector2 = inset_center + tg_dir_screen * 74.0
	draw_line(inset_center + tg_dir_screen * 52.0, tg_arrow_pt, Color(COLOR_FRIENDLY, 0.75), 1.5)
	draw_string(
		ThemeDB.fallback_font,
		tg_arrow_pt + Vector2(-18.0, 13.0),
		"← TG 14.2",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		9,
		COLOR_FRIENDLY
	)

	# Enemy delayed Ghost center marker
	draw_circle(inset_center, 5.5, COLOR_ENEMY)

	var course_colors: Array[Color] = [
		Color(1.0, 0.42, 0.30, 0.95),
		Color(1.0, 0.76, 0.28, 0.95),
		Color(0.95, 0.45, 0.72, 0.95)
	]
	for c_idx in range(enemy_courses.size()):
		var ec: Dictionary = enemy_courses[c_idx]
		var e_pts: Array = ec.get("points_lm", [])
		if e_pts.size() < 2:
			continue
		var col: Color = course_colors[c_idx % course_colors.size()]
		var poly: PackedVector2Array = PackedVector2Array()
		for pt in e_pts:
			var rel: Vector2 = pt - origin_lm
			var sp: Vector2 = inset_center + Vector2(rel.x, -rel.y) * zoom_scale
			sp.x = clampf(sp.x, box_rect.position.x + 12.0, box_rect.end.x - 12.0)
			sp.y = clampf(sp.y, box_rect.position.y + 28.0, box_rect.end.y - 12.0)
			poly.append(sp)
		draw_polyline(poly, col, 2.4, true)
		var tip: Vector2 = poly[poly.size() - 1]
		var prev: Vector2 = poly[poly.size() - 2]
		var d: Vector2 = (tip - prev).normalized()
		if d.length_squared() > 0.01:
			var s: Vector2 = Vector2(-d.y, d.x)
			draw_colored_polygon(
				PackedVector2Array([tip, tip - d * 9.0 + s * 4.5, tip - d * 9.0 - s * 4.5]),
				col
			)
		var lbl: String = ec.get("label", "")
		var lbl_x: float = clampf(tip.x - 28.0, box_rect.position.x + 8.0, box_rect.end.x - 105.0)
		var lbl_y: float = clampf(tip.y + (-8.0 if tip.y > inset_center.y else 14.0), box_rect.position.y + 34.0, box_rect.end.y - 6.0)
		draw_string(ThemeDB.fallback_font, Vector2(lbl_x, lbl_y), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, col)


func _draw_target_lock_reticle(
	pos: Vector2,
	half_size: float,
	color: Color,
	tag_text: String = "LOCK"
) -> void:
	var leg: float = 5.5
	# Four crisp CIC corner brackets around the designated target
	var corners: Array[Vector2] = [
		Vector2(-1.0, -1.0),
		Vector2(1.0, -1.0),
		Vector2(1.0, 1.0),
		Vector2(-1.0, 1.0)
	]
	for c in corners:
		var corner_pt: Vector2 = pos + c * half_size
		draw_line(corner_pt, corner_pt - Vector2(c.x * leg, 0.0), color, 2.0)
		draw_line(corner_pt, corner_pt - Vector2(0.0, c.y * leg), color, 2.0)
	draw_string(
		ThemeDB.fallback_font,
		pos + Vector2(half_size + 3.0, -half_size + 5.0),
		tag_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		9,
		color
	)


func _draw_sector_wedge(
	origin: Vector2,
	radius: float,
	start_angle: float,
	end_angle: float,
	color: Color
) -> void:
	var pts: PackedVector2Array = PackedVector2Array([origin])
	var steps: int = 12
	for i in range(steps + 1):
		var a: float = lerpf(start_angle, end_angle, float(i) / float(steps))
		pts.append(origin + Vector2(cos(a), sin(a)) * radius)
	draw_colored_polygon(pts, color)


func _to_screen(position_lm: Vector2, center: Vector2, scale: float) -> Vector2:
	return center + Vector2(position_lm.x, -position_lm.y) * scale
