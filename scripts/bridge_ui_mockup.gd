extends Control

const Mission01BridgeState = preload("res://scripts/mission_01_bridge_state.gd")
const MissionDataScript = preload("res://scripts/resources/mission_data.gd")
const CinematicActionWindow = preload("res://scripts/cinematic_action_window.gd")
const BridgeAudio = preload("res://scripts/bridge_audio.gd")

const COLOR_BACKGROUND: Color = Color(0.018, 0.035, 0.065)
const COLOR_BACKGROUND_RED: Color = Color(0.018, 0.013, 0.015)
const COLOR_PANEL: Color = Color(0.035, 0.065, 0.10)
const COLOR_PANEL_RED: Color = Color(0.036, 0.024, 0.026)
const COLOR_PANEL_EDGE: Color = Color(0.13, 0.24, 0.34)
const COLOR_PANEL_EDGE_RED: Color = Color(0.36, 0.13, 0.14)
const COLOR_TEXT: Color = Color(0.82, 0.91, 1.0)
const COLOR_MUTED: Color = Color(0.55, 0.68, 0.80)
const COLOR_FRIENDLY: Color = Color(0.30, 0.80, 1.0)
const COLOR_GHOST: Color = Color(0.35, 0.95, 0.85)
const COLOR_ENEMY: Color = Color(1.0, 0.40, 0.34)
const COLOR_PREDICTION: Color = Color(1.0, 0.80, 0.28)
const COLOR_ALERT: Color = Color(1.0, 0.38, 0.30)

class HolotankView extends Control:
	signal contact_clicked(contact_id: String)
	signal intercept_option_clicked(course: int)
	signal waypoint_plotted(target_lm: Vector2)

	var _picture: Dictionary = {}
	var _mission_state_ref = null
	var _selected_contact_id: String = "ghost"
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


	func set_mission_state(state) -> void:
		_mission_state_ref = state


	func set_selected_contact(contact_id: String) -> void:
		_selected_contact_id = contact_id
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
					var hovered: Dictionary = _find_hovered_target(event.position)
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
				var orbit_time: float = float(_picture.get("sim_time", _mission_state_ref.get_sim_time_seconds() if _mission_state_ref != null else 0.0))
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
		elif _mission_state_ref != null:
			def = _mission_state_ref.get_defense_summary()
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

		# Active EW Ghost / Decoy Drone false-flagship wedge signature (#4)
		if _mission_state_ref != null and _mission_state_ref.ew_decoy_active_remaining > 0.0:
			var decoy_off: Vector2 = Vector2(-28.0, -34.0)
			var decoy_pt: Vector2 = task_group + decoy_off
			var d_pulse: float = 0.5 + 0.5 * sin(_sweep_phase * TAU * 4.0)
			draw_line(task_group, decoy_pt, Color(0.28, 0.92, 1.0, 0.35), 1.2, true)
			draw_arc(decoy_pt, 11.0 + 4.0 * d_pulse, 0.0, TAU, 24, Color(0.28, 0.92, 1.0, 0.72), 1.6, true)
			draw_circle(decoy_pt, 3.8, Color(0.55, 0.96, 1.0, 0.90))
			draw_string(
				ThemeDB.fallback_font,
				decoy_pt + Vector2(-26.0, -16.0),
				"DECOY (%ds)" % int(ceil(_mission_state_ref.ew_decoy_active_remaining)),
				HORIZONTAL_ALIGNMENT_LEFT,
				-1.0,
				9,
				Color(0.36, 0.94, 1.0, 0.92)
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


	func _find_hovered_target(pos: Vector2) -> Dictionary:
		var best_target: Dictionary = {}
		var best_dist: float = INF
		for target in _hover_targets:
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
				var col: Color = COLOR_FRIENDLY
				if str(u.get("follow_leader_id", "")).is_empty():
					_draw_missile_range_ring(
						true_screen,
						float(u.get("strike_range_lm", 0.0)),
						lm_scale,
						col
					)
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
						"FRIENDLY (%s) · Hull %.0f%%" % [str(u.get("hull_class", "")), hull_pct],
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
			var s_col: Color
			if kind_name == "COUNTER_MISSILE":
				s_col = Color(0.95, 0.88, 0.36) if is_friendly else Color(1.0, 0.62, 0.25)
			elif not is_friendly and cm_engaged:
				s_col = Color(0.38, 0.88, 0.72) # Cyan-green tint: Counter-Missiles already intercepting this wave!
			else:
				s_col = COLOR_FRIENDLY if is_friendly else COLOR_ALERT

			draw_line(origin_s, pos_s, Color(s_col, 0.72 if not is_friendly else 0.55), 2.0 if (not is_friendly and not cm_engaged) else 1.5)
			draw_dashed_line(pos_s, tgt_s, Color(s_col, 0.50 if not is_friendly else 0.35), 1.3 if not is_friendly else 1.0, 5.0)
			var dir_v: Vector2 = (tgt_s - pos_s).normalized()
			if dir_v.length_squared() < 0.01:
				dir_v = Vector2.RIGHT
			_draw_missile_chevron(pos_s, dir_v, s_col)

			var salvo_cid: String = "salvo:" + sid
			var label_txt: String
			if kind_name == "COUNTER_MISSILE":
				label_txt = "CM ×%d" % active_n
			elif is_friendly:
				label_txt = "STRIKE ×%d" % active_n
			elif cm_engaged:
				label_txt = "INBOUND ×%d [CM INBOUND]" % active_n
			else:
				label_txt = "INBOUND ×%d [UNENGAGED]" % active_n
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


var _alert_state: String = "CRUISE CONDITION"
var _selected_speed: String = "1x"
var _selected_contact: String = "ghost"
var _selected_station: String = "ASTROGATOR"
var _time_multiplier: float = 1.0
var _battle_slowdown_active: bool = false
var _paused: bool = true
var _debrief_shown: bool = false
var _mission_state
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
var _raider_chatter_fired: bool = false
var _prev_damaged_subsys: String = ""
var _prev_repaired_subsys: String = ""
var _tot_salvo_button: Button
var _tot_salvo_status: Label
var _ew_decoy_button: Button
var _ew_decoy_status: Label
var _ew_scan_button: Button
var _ew_scan_status: Label
var _stress_bar: ProgressBar
var _stress_label: Label
var _composure_button: Button
var _subsys_labels: Dictionary = {}
var _dc_prio_buttons: Dictionary = {}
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
var _prev_contact_count: int = 1
var _prev_inbound_count: int = 0
var _prev_enemy_cm_total: int = 0
var _prev_ecm_in_flight: int = 0
var _ecm_wave_start_hits: int = 0
var _ecm_wave_initial_broadside: int = 0
var _prev_cm_in_flight: int = 0
var _cm_wave_initial_inbound: int = 0
var _cm_wave_start_intercepted: int = 0
var _prev_vox_broadside_total: int = 0
var _prev_vox_off_total: int = 0
var _prev_vox_cm_total: int = 0
var _prev_vox_broadside_hits: int = 0
var _prev_vox_broadside_misses: int = 0
var _prev_vox_enemy_impacted: int = 0
var _prev_vox_enemy_inbound: int = 0
var _pd_wave_start_pd: int = 0
var _pd_wave_start_imp: int = 0
var _prev_vox_hull_hp: float = 100.0
var _prev_vox_dd_defeated: bool = false
var _prev_vox_cruiser_state: String = "ACTIVE"
var _flee_voice_announced: bool = false
var _prev_hail_state: String = "IDLE"
var _prev_can_marines: bool = false
var _prev_intel_captured: bool = false
var _prev_can_orbit: bool = false
var _prev_can_cm: bool = false
var _prev_can_off: bool = false
var _prev_can_broadside: bool = false
var _prev_warspite_hp_sum: float = 300.0
var _sensor_mode_button: Button
var _port_sidewall_button: Button
var _starboard_sidewall_button: Button
var _intercept_buttons: Dictionary = {}
var _throttle_buttons: Dictionary = {}
var _turnover_button: Button
var _bearing_status_label: Label
var _caledon_orbit_button: Button
var _grav_drive_button: Button
var _grav_drive_status: Label
var _hyper_out_button: Button
var _intercept_status_label: Label
var _screen_order_button: Button
var _hail_contact_button: Button
var _hail_status_label: Label
var _hail_response_label: Label
var _marine_boarding_button: Button
var _marine_boarding_label: Label
var _offensive_salvo_button: Button
var _warspite_broadside_button: Button
var _counter_missile_button: Button
var _combat_controller = null
var _last_inspector_refresh_ms: int = 0
var _contacts_list_box: VBoxContainer
var _engine_cic_seen: int = 0
var _engine_reported_salvos: Dictionary = {}
var _engine_active_course_label: String = ""
var _holotank: HolotankView
var _holotank_heading_label: Label
var _mission_title_label: Label
var _map_mode_button: Button
var _briefing_overlay: Control
var _debriefing_overlay: Control
var _victory_comm_overlay: Control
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
var _tactical_pd_label: Label
var _tactical_target_label: Label
var _tactical_options_box: VBoxContainer
var _tactical_option_widgets: Dictionary = {}
var _ew_status_label: Label
var _ew_breakdown_label: Label
var _defense_status_label: Label
var _defense_aspect_label: Label
var _astrogator_order_label: Label
var _flag_comms_status_label: Label
var _engineering_outcome_label: Label
var _eng_heat_label: Label
var _eng_heat_bar: ProgressBar
var _eng_sw_boost_btn: Button
var _eng_sw_boost_status: Label
var _eng_dc_btn: Button
var _eng_dc_status: Label
var _eng_tube_repair_btn: Button
var _eng_tube_repair_status: Label
var _eng_overdrive_btn: Button
var _eng_overdrive_status: Label
var _prev_reactor_tripped: bool = false
var _order_status: Label
var _prototype_tag_label: Label
var _offensive_magazine_label: Label
var _offensive_salvo_status: Label
var _warspite_magazine_label: Label
var _warspite_broadside_status: Label
var _counter_magazine_label: Label
var _counter_missile_status: Label


func _create_active_mission_state():
	var camp: Node = get_node_or_null("/root/CampaignState")
	if camp != null and camp.active_mission_id == "mission_02a":
		return Mission01BridgeState.new(20261221, MissionDataScript.create_mission_02a_starfall())
	if camp != null and camp.active_mission_id == "mission_02b":
		return Mission01BridgeState.new(20261222, MissionDataScript.create_mission_02b_ghost_trail())
	return Mission01BridgeState.new()


func _create_active_scenario():
	var MissionScenarioRef = preload("res://scripts/combat/mission_scenario.gd")
	var camp: Node = get_node_or_null("/root/CampaignState")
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
	_mission_state = _create_active_mission_state()
	_selected_contact = (
		"convoy_alpha" if _mission_state.is_ghost_trail()
		else ("cruisers" if _mission_state.is_operation_starfall() else "ghost")
	)
	_audio = BridgeAudio.new()
	add_child(_audio)
	get_viewport().gui_embed_subwindows = false
	_build_layout()
	_build_briefing_overlay()
	_build_debriefing_overlay()
	_setup_action_window()
	_reset_immersion_trackers()
	_sync_all_ui()
	# Switch live Bridge to the unified CombatEngine via declarative MissionScenario!
	load_scenario(_create_active_scenario())
	_pause_button.text = "RESUME"


func _reset_immersion_trackers() -> void:
	_prev_contact_count = _mission_state.get_available_contact_ids().size()
	_prev_inbound_count = 0
	_prev_enemy_cm_total = 0
	_prev_ecm_in_flight = 0
	_ecm_wave_start_hits = 0
	_ecm_wave_initial_broadside = 0
	_prev_cm_in_flight = 0
	_cm_wave_initial_inbound = 0
	_cm_wave_start_intercepted = 0
	_prev_vox_broadside_total = 0
	_prev_vox_off_total = 0
	_prev_vox_cm_total = 0
	_prev_vox_broadside_hits = 0
	_prev_vox_broadside_misses = 0
	_prev_vox_enemy_impacted = 0
	_prev_vox_enemy_inbound = 0
	_pd_wave_start_pd = 0
	_pd_wave_start_imp = 0
	_prev_vox_hull_hp = _mission_state.warspite_hull_hp
	_prev_vox_dd_defeated = false
	_prev_vox_cruiser_state = "ACTIVE"
	_flee_voice_announced = false
	_prev_reactor_tripped = false
	_countdown_last_sec = -1
	_brace_voice_fired_wave = false
	_raider_chatter_fired = false
	_prev_damaged_subsys = ""
	_prev_repaired_subsys = ""
	_bridge_shake_timer = 0.0
	_prev_hail_state = "IDLE"
	_prev_can_marines = false
	_prev_intel_captured = false
	_prev_can_orbit = false
	_prev_can_cm = false
	_prev_can_off = false
	_prev_can_broadside = false
	_prev_warspite_hp_sum = (
		_mission_state.warspite_hull_hp
		+ _mission_state.warspite_port_sidewall_hp
		+ _mission_state.warspite_starboard_sidewall_hp
	)
	_hit_flash = 0.0
	_callout_timer = 0.0
	if is_instance_valid(_callout_panel):
		_callout_panel.visible = false


func _setup_action_window() -> void:
	_action_window = CinematicActionWindow.new()
	_action_window.set_mission_state(_mission_state)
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
	if _combat_controller != null:
		if not _mission_state.is_battle_stations() and _selected_station == "TACTICAL":
			_select_station("ASTROGATOR")
		_refresh_combat_engine_ui()
		_refresh_auto_pause_button()
		_refresh_speed_buttons()
		_refresh_station_buttons()
		_refresh_sfx_button()
		return
	if not _mission_state.is_battle_stations() and _selected_station == "TACTICAL":
		_select_station("ASTROGATOR")
	else:
		_refresh_station_buttons()
	_refresh_auto_pause_button()
	_refresh_speed_buttons()
	_refresh_contact_visibility()
	_refresh_mission_clock()
	_refresh_tactical_picture()
	_refresh_ew_status()
	_refresh_defense_status()
	_refresh_order_status()
	_refresh_offensive_salvo_status()
	_refresh_counter_missile_status()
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
		var mid_raw: String = str(_combat_controller.mission_id)
		var mid_disp: String = ("MISSION " + mid_raw.substr(1)) if mid_raw.begins_with("M") else mid_raw
		_prototype_tag_label.text = "PROTOTYPE  ·  LAYERED DEFENSE  ·  " + mid_disp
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
	if _tactical_options_box != null and _tactical_target_label != null:
		var opts: Array[Dictionary] = []
		if insp.get("valid", false) and insp.get("kind", "") == "UNIT":
			_tactical_target_label.text = "TARGET: %s · %.1f lm (%s)" % [str(insp["display_name"]), float(insp["distance_lm"]), str(insp["iff_name"])]
			_tactical_target_label.add_theme_color_override("font_color", COLOR_ENEMY if str(insp["iff_name"]) == "HOSTILE" else COLOR_PREDICTION)
			if bool(insp.get("can_scan", false)):
				opts.append({"id": "engine_scan", "title": "TRANSPONDER INTERROGATION", "btn": "SCAN TRANSPONDER (SPECTRE)", "enabled": true})
			if str(insp.get("iff_name", "")) == "HOSTILE":
				var fl = _combat_controller.engine.get_unit(_combat_controller.flagship_id)
				var sim_t: float = float(pic.get("sim_time", 0.0))
				var fl_rem: int = fl.strike_salvos_remaining if fl != null else 0
				var fl_max: int = fl.strike_salvos_max if fl != null else 0
				var fl_tubes_act: int = fl.get_active_strike_tubes() if fl != null else 6
				var fl_cd: float = maxf(0.0, fl.strike_reload_ready_time - sim_t) if fl != null else 0.0
				var fl_unmasked: bool = bool(insp.get("broadside_unmasked", true))
				var fl_txt: String = (
					"ALL TUBES OFFLINE — REPAIR IN ENGINEERING" if fl_tubes_act <= 0
					else ("UNMASK BROADSIDE (ROLL PORT/STBD)" if not fl_unmasked
					else ("BROADSIDE EMPTY (0/%d)" % fl_max if fl_rem <= 0
					else ("RELOADING BROADSIDE %02d:%02d · MAG %d/%d" % [int(fl_cd) / 60, int(fl_cd) % 60, fl_rem, fl_max] if fl_cd > 0.5
					else "FIRE WARSPITE BROADSIDE (×%d) · MAG %d/%d" % [fl_tubes_act, fl_rem, fl_max])))
				)
				var tot_ok: bool = bool(insp.get("can_strike", false)) and fl_rem >= 2 and fl_tubes_act > 0
				var tot_txt: String = (
					"ALL TUBES OFFLINE — REPAIR IN ENGINEERING" if fl_tubes_act <= 0
					else ("UNMASK BROADSIDE (ROLL PORT/STBD)" if not fl_unmasked
					else ("TOT SALVO (NEEDS ≥2 MAG)" if fl_rem < 2
					else ("RELOADING TOT %02d:%02d · MAG %d/%d" % [int(fl_cd) / 60, int(fl_cd) % 60, fl_rem, fl_max] if fl_cd > 0.5
					else "FIRE TOT SALVO (×%d) · MAG %d/%d" % [fl_tubes_act * 2, fl_rem, fl_max])))
				)
				var esc_rem: int = 0
				var esc_max: int = 0
				var esc_min_cd: float = INF
				for uid_e in _combat_controller.engine.units:
					if uid_e == _combat_controller.flagship_id:
						continue
					var eu = _combat_controller.engine.units[uid_e]
					if eu.is_alive() and eu.get_iff_name() == "FRIENDLY" and eu.strike_tubes > 0:
						esc_rem += eu.strike_salvos_remaining
						esc_max += eu.strike_salvos_max
						if eu.strike_salvos_remaining > 0:
							esc_min_cd = minf(esc_min_cd, maxf(0.0, eu.strike_reload_ready_time - sim_t))
				var esc_txt: String = (
					"ESCORT MAGS EMPTY (0/%d)" % esc_max if esc_rem <= 0
					else ("ESCORTS RELOADING %02d:%02d · MAG %d/%d" % [int(esc_min_cd) / 60, int(esc_min_cd) % 60, esc_rem, esc_max] if (esc_min_cd < INF and esc_min_cd > 0.5)
					else "FIRE ESCORT STRIKE · MAG %d/%d" % [esc_rem, esc_max])
				)
				var gq_manned: bool = _mission_state.is_battle_stations()
				opts.append({"id": "engine_broadside", "title": "WARSPITE BROADSIDE", "btn": fl_txt if gq_manned else "BATTLE STATIONS REQUIRED", "enabled": gq_manned and bool(insp.get("can_strike", false))})
				opts.append({"id": "engine_escort_strike", "title": "ESCORT STRIKE", "btn": esc_txt if gq_manned else "BATTLE STATIONS REQUIRED", "enabled": gq_manned and bool(insp.get("can_escort_strike", false))})
				opts.append({"id": "engine_tot", "title": "TIME-ON-TARGET SALVO", "btn": tot_txt if gq_manned else "BATTLE STATIONS REQUIRED", "enabled": gq_manned and tot_ok})
		elif insp.get("valid", false) and insp.get("kind", "") == "SALVO":
			_tactical_target_label.text = "CM LOCK: %s (×%d) — Click FIRE COUNTER-MISSILE below." % [str(insp["salvo_id"]), int(insp["active_count"])]
			_tactical_target_label.add_theme_color_override("font_color", COLOR_ALERT)
		else:
			_tactical_target_label.text = "Select a contact or inbound salvo on the Holotank."
			_tactical_target_label.add_theme_color_override("font_color", COLOR_MUTED)

		var need_rebuild: bool = opts.size() != _tactical_option_widgets.size()
		if not need_rebuild:
			for o in opts:
				if not _tactical_option_widgets.has(o["id"]):
					need_rebuild = true
					break
		if need_rebuild:
			for ch in _tactical_options_box.get_children():
				ch.queue_free()
			_tactical_option_widgets.clear()
			for o in opts:
				var btn_w: Button = _make_button(o["btn"], COLOR_FRIENDLY)
				btn_w.custom_minimum_size.y = 30.0
				btn_w.pressed.connect(_execute_tactical_weapon.bind(o["id"]))
				_tactical_options_box.add_child(btn_w)
				_tactical_option_widgets[o["id"]] = {"button": btn_w}
		for o in opts:
			if _tactical_option_widgets.has(o["id"]):
				var b_ref: Button = _tactical_option_widgets[o["id"]]["button"]
				b_ref.text = str(o["btn"])
				b_ref.disabled = not bool(o["enabled"])
		# Hide legacy static ToT button/status in CombatEngine mode (replaced by dynamic engine_tot option above)
		if _tot_salvo_button != null:
			_tot_salvo_button.visible = false
		if _tot_salvo_status != null:
			_tot_salvo_status.visible = false

	var cm_rem_total: int = 0
	var cm_max_total: int = 0
	var cm_min_cd: float = INF
	var sim_now: float = float(pic.get("sim_time", 0.0))
	for uid_cm in _combat_controller.engine.units:
		var ucm = _combat_controller.engine.units[uid_cm]
		if ucm.is_alive() and ucm.get_iff_name() == "FRIENDLY" and ucm.cm_tubes > 0:
			cm_rem_total += ucm.cm_salvos_remaining
			cm_max_total += ucm.cm_salvos_max
			if ucm.cm_salvos_remaining > 0:
				cm_min_cd = minf(cm_min_cd, maxf(0.0, ucm.cm_reload_ready_time - sim_now))
	if _counter_magazine_label != null:
		if cm_rem_total <= 0:
			_counter_magazine_label.text = "CM TUBES: EMPTY · MAGAZINE: 0/%d SALVOS" % cm_max_total
			_counter_magazine_label.add_theme_color_override("font_color", COLOR_ALERT)
		elif cm_min_cd < INF and cm_min_cd > 0.5:
			_counter_magazine_label.text = "CM TUBES: RELOADING %02d:%02d · MAG: %d/%d" % [int(cm_min_cd) / 60, int(cm_min_cd) % 60, cm_rem_total, cm_max_total]
			_counter_magazine_label.add_theme_color_override("font_color", COLOR_PREDICTION)
		else:
			_counter_magazine_label.text = "CM TUBES: READY · TASK GROUP MAG: %d/%d SALVOS" % [cm_rem_total, cm_max_total]
			_counter_magazine_label.add_theme_color_override("font_color", COLOR_FRIENDLY)
	# Check if the selected inbound salvo (or all inbound salvos) are inside the 0.45 lm CM minimum arming range
	var cm_too_close: bool = false
	var cm_min_dist: float = INF
	var selected_salvo_checked: bool = false
	if _selected_contact.begins_with("salvo:"):
		var sel_s = _combat_controller.engine.get_salvo(_selected_contact.substr(6))
		if sel_s != null and sel_s.is_active() and not sel_s.is_friendly:
			selected_salvo_checked = true
			cm_min_dist = _combat_controller.engine.salvo_distance_to_unit_lm(sel_s, _combat_controller.flagship_id)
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

	var gq_active: bool = _mission_state.is_battle_stations()
	if _counter_missile_button != null:
		_counter_missile_button.disabled = (not gq_active or inbound_count <= 0 or cm_too_close or cm_rem_total <= 0 or (cm_min_cd < INF and cm_min_cd > 0.5))
		_counter_missile_button.text = (
			"BATTLE STATIONS REQUIRED"
			if not gq_active
			else (
				"TOO CLOSE FOR CM (< 0.45 lm)"
				if (inbound_count > 0 and cm_too_close)
				else "FIRE COUNTER-MISSILE"
			)
		)
	if _counter_missile_status != null:
		if not gq_active:
			_counter_missile_status.text = "SOUND BATTLE STATIONS TO MAN MISSILE DEFENSE"
			_counter_missile_status.add_theme_color_override("font_color", COLOR_ALERT)
		elif inbound_count > 0 and cm_too_close:
			_counter_missile_status.text = "TOO CLOSE FOR CM (%.2f lm < 0.45 lm) — TERMINAL PD ONLY!" % cm_min_dist
			_counter_missile_status.add_theme_color_override("font_color", COLOR_ALERT)
		elif inbound_count > 0:
			_counter_missile_status.text = "%d INBOUND WARHEADS TRACKED — CM INTERCEPT READY" % inbound_count
			_counter_missile_status.add_theme_color_override("font_color", COLOR_ALERT)
		else:
			_counter_missile_status.text = "NO INBOUND HOSTILE SALVOS TRACKED"
			_counter_missile_status.add_theme_color_override("font_color", COLOR_MUTED)

	# 4. Sidewall Aspect Buttons, Astrogator Intercept Buttons & EW Controls
	var flag = _combat_controller.engine.get_unit(_combat_controller.flagship_id)
	if flag != null:
		var asp_names: Array[String] = ["FORE (UNSHIELDED THROAT)", "PORT SIDEWALL", "STARBOARD SIDEWALL", "AFT (UNSHIELDED THROAT)"]
		var asp_cur: int = clampi(flag.presented_aspect, 0, 3)
		if _defense_aspect_label != null:
			_defense_aspect_label.text = "PRESENTED ASPECT: " + asp_names[asp_cur]
			_defense_aspect_label.add_theme_color_override("font_color", COLOR_FRIENDLY if (asp_cur == 1 or asp_cur == 2) else COLOR_ALERT)
		if _astrogator_order_label != null:
			if not gq_active:
				_astrogator_order_label.text = "Raise BATTLE STATIONS (top bar) to enable sidewall roll maneuvers."
				_astrogator_order_label.add_theme_color_override("font_color", COLOR_ALERT)
			else:
				_astrogator_order_label.text = "Sidewall roll ready — select PORT or STARBOARD to angle shields."
				_astrogator_order_label.add_theme_color_override("font_color", COLOR_MUTED)
		if _port_sidewall_button != null:
			_port_sidewall_button.disabled = (not gq_active) or (asp_cur == 1)
			_port_sidewall_button.tooltip_text = "Sound BATTLE STATIONS to roll sidewalls." if not gq_active else "Roll ship to present Port sidewall."
		if _starboard_sidewall_button != null:
			_starboard_sidewall_button.disabled = (not gq_active) or (asp_cur == 2)
			_starboard_sidewall_button.tooltip_text = "Sound BATTLE STATIONS to roll sidewalls." if not gq_active else "Roll ship to present Starboard sidewall."

	var has_unit_target: bool = insp.get("valid", false) and insp.get("kind", "") == "UNIT"
	for course_key in _intercept_buttons:
		var ibtn: Button = _intercept_buttons[course_key]
		ibtn.disabled = not has_unit_target
	var hyper_active_e: bool = bool(pic.get("hyper_out_active", false))
	var hyper_eta_e: int = int(ceil(float(pic.get("hyper_eta_seconds", 0.0))))
	var hyper_dist_e: float = float(pic.get("hyper_distance_lm", 0.0))
	if _hyper_out_button != null:
		_hyper_out_button.disabled = false
		_hyper_out_button.text = (
			"HYPER OUT ACTIVE  ·  ETA %02d:%02d" % [hyper_eta_e / 60, hyper_eta_e % 60]
			if hyper_active_e
			else "EMERGENCY HYPER OUT (CROSS HYPER-LIMIT)"
		)
	if _intercept_status_label != null:
		if hyper_active_e:
			_intercept_status_label.text = "HYPER-LIMIT ESCAPE BURN  ·  ETA %02d:%02d  (%.2f lm to boundary)" % [hyper_eta_e / 60, hyper_eta_e % 60, hyper_dist_e]
			_intercept_status_label.add_theme_color_override("font_color", COLOR_PREDICTION)
		elif has_unit_target:
			var course_note: String = (" · Active: " + _engine_active_course_label) if not _engine_active_course_label.is_empty() else ""
			_intercept_status_label.text = "INTERCEPT TARGET: %s (%.1f lm)%s" % [str(insp["display_name"]), float(insp["distance_lm"]), course_note]
			_intercept_status_label.add_theme_color_override("font_color", COLOR_FRIENDLY if not _engine_active_course_label.is_empty() else COLOR_PREDICTION)
		elif not _engine_active_course_label.is_empty():
			_intercept_status_label.text = "ACTIVE COURSE: " + _engine_active_course_label
			_intercept_status_label.add_theme_color_override("font_color", COLOR_FRIENDLY)
		else:
			_intercept_status_label.text = "Select any ship or convoy contact to plot Astrogator intercept courses."
			_intercept_status_label.add_theme_color_override("font_color", COLOR_MUTED)
	if flag != null and _grav_drive_button != null:
		var ds_name: String = flag.get_drive_state_name()
		if ds_name == "OFFLINE":
			_grav_drive_button.disabled = false
			_grav_drive_button.text = "POWER UP GRAV-DRIVE (WEDGE ONLINE)"
			if _grav_drive_status != null:
				_grav_drive_status.text = "GRAV-DRIVE: DARK (BALLISTIC DRIFT) · Stealth active, sidewalls & thrust offline."
				_grav_drive_status.add_theme_color_override("font_color", COLOR_GHOST)
		elif ds_name == "SPINNING_UP":
			var rem_w: float = maxf(0.0, flag.wedge_ready_time - sim_now)
			_grav_drive_button.disabled = true
			_grav_drive_button.text = "WEDGE SPINNING UP (%02d:%02d)..." % [int(rem_w) / 60, int(rem_w) % 60]
			if _grav_drive_status != null:
				_grav_drive_status.text = "Bringing gravity wedges online — signature exposed, sidewalls offline until ready."
				_grav_drive_status.add_theme_color_override("font_color", COLOR_PREDICTION)
		else:
			_grav_drive_button.disabled = false
			_grav_drive_button.text = "GO DARK (DROP GRAV-DRIVE / BALLISTIC)"
			if _grav_drive_status != null:
				_grav_drive_status.text = "GRAV-DRIVE: ONLINE · Full thrust & sidewalls active (detectable on passive gravitic sensors)."
				_grav_drive_status.add_theme_color_override("font_color", COLOR_FRIENDLY)
	if flag != null and _turnover_button != null:
		var f_vel: PackedFloat64Array = _combat_controller.engine.get_unit_state(flag.unit_id)["velocity"]
		var spd_c: float = sqrt(f_vel[0] * f_vel[0] + f_vel[1] * f_vel[1]) / 299792458.0
		_turnover_button.disabled = spd_c < 0.0002
		_turnover_button.text = "ALL STOP (0.000c)" if spd_c < 0.0002 else "FLIP & BRAKE (%.3fc)" % spd_c
	if flag != null and _sensor_mode_button != null:
		var CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
		var is_act: bool = flag.sensor_mode == CombatUnitRef.SensorMode.ACTIVE
		_sensor_mode_button.disabled = false
		_sensor_mode_button.text = "RETURN TO PASSIVE SENSORS" if is_act else "ENABLE ACTIVE SENSORS"
		if _ew_status_label != null:
			_ew_status_label.text = "EW: %s" % ("ACTIVE (EXPOSED)" if is_act else "PASSIVE (EMCON)")
			_ew_status_label.add_theme_color_override("font_color", COLOR_PREDICTION if is_act else COLOR_GHOST)
	if _ew_decoy_button != null:
		var decoy_charges: int = 0
		var decoy_active_s: float = 0.0
		for uid_d in _combat_controller.engine.units:
			var ud = _combat_controller.engine.units[uid_d]
			if ud.is_alive() and ud.get_iff_name() == "FRIENDLY":
				decoy_charges += ud.ew_decoy_charges
				decoy_active_s = maxf(decoy_active_s, ud.ew_decoy_active_remaining)
		if decoy_active_s > 0.0:
			_ew_decoy_button.disabled = true
			_ew_decoy_button.text = "DECOY ACTIVE (%ds) · +25%% PD" % int(ceil(decoy_active_s))
			if _ew_decoy_status != null:
				_ew_decoy_status.text = "False flagship wedge blooming (+25% PD & EW deflection). %d charges left." % decoy_charges
				_ew_decoy_status.add_theme_color_override("font_color", COLOR_GHOST)
		else:
			_ew_decoy_button.disabled = (decoy_charges <= 0)
			_ew_decoy_button.text = "DEPLOY DECOY DRONE (%d LEFT)" % decoy_charges
			if _ew_decoy_status != null:
				_ew_decoy_status.text = "Ready — launches Ghost Decoy Drone (+25% PD & EW deflection)." if decoy_charges > 0 else "Decoy drone racks depleted."
				_ew_decoy_status.add_theme_color_override("font_color", COLOR_GHOST if decoy_charges > 0 else COLOR_MUTED)
	if _ew_scan_button != null:
		var is_m02b: bool = str(pic.get("mission_id", "")) == "M02B"
		var can_scan_sel: bool = bool(insp.get("can_scan", false))
		_ew_scan_button.visible = is_m02b or can_scan_sel
		if _ew_scan_button.visible:
			_ew_scan_button.disabled = not can_scan_sel
			if has_unit_target:
				var d_lm: float = float(insp.get("distance_lm", 0.0))
				var d_name: String = str(insp.get("display_name", "CONTACT")).substr(0, 18)
				_ew_scan_button.text = (
					"SPECTRE: SCAN %s" % d_name
					if can_scan_sel
					else "SPECTRE SCAN (%.1f / 4.0 LM)" % d_lm
				)
			else:
				_ew_scan_button.text = "SPECTRE: SELECT CONVOY TO SCAN"

	# 5. Live Engineering Station Integrity, Heat, Sidewall Boost, Damage Control & Overdrive
	if flag != null:
		var hull_p: float = (flag.hull_hp / maxf(1.0, flag.max_hull_hp)) * 100.0
		var port_p: float = (flag.port_sidewall_hp / maxf(1.0, flag.max_sidewall_hp)) * 100.0
		var stbd_p: float = (flag.starboard_sidewall_hp / maxf(1.0, flag.max_sidewall_hp)) * 100.0
		if _defense_status_label != null:
			var status_lines: Array[String] = [
				"WARSPITE HULL: %.0f%%" % hull_p,
				"PORT SIDEWALL: %.0f%%  ·  STBD: %.0f%%" % [port_p, stbd_p]
			]
			if flag.strike_tubes_damaged > 0:
				status_lines.append("MISSILE TUBES: %d/%d ONLINE [DAMAGED]" % [flag.get_active_strike_tubes(), flag.strike_tubes])
			var any_escort_dmg: bool = false
			for e_uid in _combat_controller.engine.units:
				var eu = _combat_controller.engine.units[e_uid]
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
			_defense_status_label.text = "\n".join(status_lines)
			_defense_status_label.add_theme_color_override("font_color", COLOR_ALERT if (hull_p < 50.0 or any_escort_dmg) else (COLOR_PREDICTION if hull_p < 85.0 else COLOR_FRIENDLY))
		if _engineering_outcome_label != null:
			_engineering_outcome_label.text = (
				"STATUS: HULL BREACHES REPORTED — DISPATCH DC!" if hull_p < 85.0
				else ("STATUS: SIDEWALLS ABSORBING FIRE" if (port_p < 95.0 or stbd_p < 95.0) else "STATUS: ALL SYSTEMS NOMINAL")
			)
			_engineering_outcome_label.add_theme_color_override("font_color", COLOR_ALERT if hull_p < 85.0 else COLOR_MUTED)
		var heat_v: float = _combat_controller.eng_reactor_heat
		if _eng_heat_label != null:
			_eng_heat_label.text = "%d%%" % int(round(heat_v))
		if _eng_heat_bar != null:
			_eng_heat_bar.value = heat_v
		var sw_cd: float = maxf(0.0, _combat_controller.eng_sw_boost_ready_time - sim_now)
		if _eng_sw_boost_btn != null:
			_eng_sw_boost_btn.disabled = (sw_cd > 0.5)
			_eng_sw_boost_btn.text = "CAPACITOR COOLDOWN (%02d:%02d)" % [int(sw_cd) / 60, int(sw_cd) % 60] if sw_cd > 0.5 else "SIDEWALL CAPACITOR BOOST (+38 HP)"
		if _eng_sw_boost_status != null:
			_eng_sw_boost_status.text = "Ready to surge +38 HP into presented sidewall." if sw_cd <= 0.5 else "Capacitor banks cycling."
		if _eng_dc_btn != null:
			var sw_blown: bool = (flag.port_sidewall_hp <= 0.0) or (flag.starboard_sidewall_hp <= 0.0)
			var need_dc: bool = (flag.hull_hp < flag.max_hull_hp * 0.90) or sw_blown or (flag.subsys_reactor_hp < 99.0) or (flag.subsys_fire_control_hp < 99.0)
			_eng_dc_btn.disabled = (not need_dc and not _combat_controller.eng_dc_active)
			_eng_dc_btn.text = "DAMAGE CONTROL: ACTIVE (PATCHING)" if _combat_controller.eng_dc_active else "DISPATCH DAMAGE CONTROL"
		if _eng_dc_status != null:
			_eng_dc_status.text = "Patching hull & blown sidewall emitters." if _combat_controller.eng_dc_active else ("Sidewall collapsed or hull damaged — ready to dispatch." if (flag.hull_hp < flag.max_hull_hp * 0.90 or flag.port_sidewall_hp <= 0.0 or flag.starboard_sidewall_hp <= 0.0) else "Available on hull damage or sidewall collapse.")
		var show_tube_repair: bool = (flag.strike_tubes_damaged > 0) or _combat_controller.eng_tube_repair_active
		if _eng_tube_repair_btn != null:
			_eng_tube_repair_btn.visible = show_tube_repair
			if show_tube_repair:
				_eng_tube_repair_btn.disabled = false
				if _combat_controller.eng_tube_repair_active:
					_eng_tube_repair_btn.text = "REPAIRING MISSILE TUBES (%d/%d · %.0f%%)" % [
						flag.get_active_strike_tubes(),
						flag.strike_tubes,
						clampf(_combat_controller.eng_tube_repair_progress * 100.0, 0.0, 99.0)
					]
				else:
					_eng_tube_repair_btn.text = "REPAIR MISSILE TUBES (%d OFFLINE)" % flag.strike_tubes_damaged
		if _eng_tube_repair_status != null:
			_eng_tube_repair_status.visible = show_tube_repair
			if show_tube_repair:
				_eng_tube_repair_status.text = (
					"Ordnance crews restoring damaged launch tubes (%d/%d online)." % [flag.get_active_strike_tubes(), flag.strike_tubes]
					if _combat_controller.eng_tube_repair_active
					else "Sidewall breach knocked %d missile tube(s) out of order — dispatch repair crew." % flag.strike_tubes_damaged
				)
				_eng_tube_repair_status.add_theme_color_override("font_color", COLOR_FRIENDLY if _combat_controller.eng_tube_repair_active else COLOR_ALERT)
		if _eng_overdrive_btn != null:
			_eng_overdrive_btn.disabled = false
			_eng_overdrive_btn.text = "REACTOR OVERDRIVE: ON" if _combat_controller.eng_overdrive_active else "REACTOR OVERDRIVE: OFF"
		if _eng_overdrive_status != null:
			_eng_overdrive_status.text = "Overdrive active — monitor reactor heat." if _combat_controller.eng_overdrive_active else "Ready for emergency thrust boost."

	# 5a. Update Astrogator Plot Orbit button for clickable planets / mission orbit target
	if _caledon_orbit_button != null:
		var orb_bid: String = ""
		var orb_name: String = ""
		if _selected_contact.begins_with("body:"):
			orb_bid = _selected_contact.substr(5)
			var bi: Dictionary = _combat_controller.get_body_world_pos_lm(orb_bid)
			if bi.get("found", false):
				orb_name = str(bi["name"])
		elif _combat_controller.scenario != null and _combat_controller.scenario.victory_rules.has("orbit_body_id"):
			orb_bid = str(_combat_controller.scenario.victory_rules.get("orbit_body_id", ""))
			orb_name = str(_combat_controller.scenario.victory_rules.get("orbit_body_name", "CALEDON PRIME"))
		var orb_check: Dictionary = _combat_controller.can_plot_mission_orbit(orb_bid)
		_caledon_orbit_button.disabled = orb_bid.is_empty() or not bool(orb_check.get("ok", false))
		var short_orb: String = orb_name.split("(")[0].strip_edges().to_upper()
		_caledon_orbit_button.clip_text = true
		_caledon_orbit_button.text = ("PLOT ORBIT: %s" % short_orb) if not short_orb.is_empty() else "PLOT ORBIT (SELECT PLANET)"
		if not bool(orb_check.get("ok", true)) and not orb_bid.is_empty():
			_caledon_orbit_button.tooltip_text = str(orb_check.get("reason", "Defeat all hostile contacts first."))
		else:
			_caledon_orbit_button.tooltip_text = "Plot orbital approach to %s." % (orb_name if not orb_name.is_empty() else "selected planet")

	# 5b. Live FLAG COMMS Marine Boarding button & status
	if _marine_boarding_button != null:
		var bs: Dictionary = _combat_controller.get_boarding_status()
		var b_st: String = str(bs.get("state", "UNAVAILABLE"))
		_marine_boarding_button.disabled = not _combat_controller.can_dispatch_marines()
		if b_st == "COMPLETED":
			_marine_boarding_button.text = "INTEL CAPTURED  ·  THE VAELOR HEGEMONY"
			if _marine_boarding_label != null:
				_marine_boarding_label.add_theme_color_override("font_color", COLOR_FRIENDLY)
		elif b_st == "IN_PROGRESS":
			_marine_boarding_button.text = "BOARDING IN PROGRESS  (%.0f%%)" % (float(bs.get("progress", 0.0)) * 100.0)
			if _marine_boarding_label != null:
				_marine_boarding_label.add_theme_color_override("font_color", COLOR_PREDICTION)
		else:
			_marine_boarding_button.text = "DISPATCH MARINE BOARDING SHUTTLE"
			if _marine_boarding_label != null:
				_marine_boarding_label.add_theme_color_override("font_color", COLOR_PREDICTION if _combat_controller.can_dispatch_marines() else COLOR_MUTED)
		if _marine_boarding_label != null:
			_marine_boarding_label.text = str(bs.get("text", ""))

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
				"MISSILE_TUBES_DAMAGED",
				"MISSILE_TUBE_REPAIRED"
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
		elif et2 == "GHOST_SIGNAL_ALERT":
			var g_speaker: String = str(d2.get("speaker", "SENSORS")).to_upper()
			var g_text: String = str(d2.get("text", "Ghost gravitic transient detected!"))
			var g_voice: String = str(d2.get("voice_id", ""))
			var g_urgent: bool = bool(d2.get("urgent", false))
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
	for s in pic.get("salvos", []):
		if not bool(s.get("is_friendly", false)) and str(s.get("kind_name", "")) == "STRIKE":
			var sid: String = str(s.get("salvo_id", ""))
			if not _engine_reported_salvos.has(sid):
				_engine_reported_salvos[sid] = true
				if _audio != null:
					_audio.play_klaxon()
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
				_show_officer_callout("TACTICAL", "MISSILE WARNING — INBOUND SALVO [%s] (×%d) TARGETING %s!" % [sid, cnt, tgt.to_upper()], COLOR_ALERT)
				_set_status("INBOUND HOSTILE SALVO [%s] (×%d) DETECTED" % [sid, cnt], COLOR_ALERT)


func _process(delta: float) -> void:
	if _combat_controller != null:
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
		return
	if not _paused:
		var effective_multiplier: float = _mission_state.get_effective_time_multiplier(_time_multiplier)
		var cm_eta: float = _mission_state.get_counter_missile_intercept_remaining_seconds()
		var cm_imminent: bool = (
			_mission_state.counter_missile_state == Mission01BridgeState.CounterMissileState.IN_FLIGHT
			and cm_eta > 0.0
			and cm_eta <= 6.0
		)
		var in_battle_cam: bool = (
			_action_window != null
			and _action_window.visible
			and (_action_window.is_in_battle_sequence() or cm_imminent)
			and effective_multiplier <= 50.0
		)
		if in_battle_cam and effective_multiplier > 1.0:
			effective_multiplier = 1.0
			if not _battle_slowdown_active:
				_battle_slowdown_active = true
				_set_status("3D BATTLE SEQUENCE  ·  AUTO 1x (RESUMES %s)" % _selected_speed, COLOR_PREDICTION)
		elif _battle_slowdown_active:
			_battle_slowdown_active = false
			_set_status("TIME COMPRESSION RESUMED  ·  %s" % _selected_speed, COLOR_MUTED)
		_mission_state.advance_frame(delta, effective_multiplier)
		var auto_pause_reason: String = _mission_state.consume_auto_pause_reason()
		if not auto_pause_reason.is_empty():
			_paused = true
			_pause_button.text = "RESUME"
			_set_status("AUTO-PAUSE  ·  " + auto_pause_reason, COLOR_ALERT)
	if (
		not _debrief_shown
		and _mission_state.mission_outcome != Mission01BridgeState.MissionOutcome.IN_PROGRESS
	):
		_debrief_shown = true
		_paused = true
		_pause_button.text = "RESUME"
		_show_debriefing()
	_refresh_contact_visibility()
	_refresh_mission_clock()
	_refresh_tactical_picture()
	_refresh_ew_status()
	_refresh_defense_status()
	_refresh_order_status()
	_refresh_offensive_salvo_status()
	_refresh_counter_missile_status()
	_refresh_station_buttons()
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
	var target_red: float = 1.0 if _mission_state.is_battle_stations() else 0.0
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

	# Poll live mission events for klaxons, chimes, comms trills & officer callouts
	var avail_ids: Array[String] = _mission_state.get_available_contact_ids()
	if avail_ids.size() > _prev_contact_count:
		var newest_id: String = avail_ids[avail_ids.size() - 1]
		var newest_def: Dictionary = _mission_state.get_contact_definition(newest_id)
		_audio.play_klaxon()
		_audio.play_voice("sensors_cruisers" if newest_id == "cruisers" else "sensors_new_contact", true)
		_show_officer_callout("SENSORS", "NEW CONTACT DETECTED — %s" % newest_def.get("title", newest_id.to_upper()), COLOR_ALERT)
	_prev_contact_count = avail_ids.size()

	var inbound_n: int = _mission_state.get_reported_inbound_enemy_missiles().size()
	var new_launch_detected: bool = inbound_n > _prev_inbound_count
	if new_launch_detected:
		_audio.play_klaxon()
		_audio.play_voice("tactical_missile_launch", true)
		_show_officer_callout("TACTICAL", "MISSILE LAUNCH DETECTED — ×%d INBOUND ON TG 14.2!" % inbound_n, COLOR_ALERT)
		_mission_state.crew_stress = clampf(_mission_state.crew_stress + 8.0, 0.0, 100.0)
		if not _raider_chatter_fired:
			_raider_chatter_fired = true
			_audio.play_voice("raider_intercept_chatter")
	_prev_inbound_count = inbound_n

	# Dynamic CIC Tension Soundscape (#5) & 10-Second Imminent Impact Countdown (#8)
	var nearest_imp: float = _mission_state.get_nearest_inbound_impact_seconds()
	var tension_target: float = 0.0
	if _mission_state.get_mission_outcome_name() != "IN_PROGRESS" or _mission_state.get_intercept_course_name() == "ORBIT_CALEDON":
		tension_target = 0.0
	elif nearest_imp > 0.0 and nearest_imp <= 60.0:
		tension_target = 0.95
	elif _mission_state.is_battle_stations():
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

	var salvo_now: Dictionary = _mission_state.get_salvo_summary()
	var cm_flight_now: int = int(salvo_now.get("counter_in_flight", 0))
	if cm_flight_now > 0 and _prev_cm_in_flight == 0:
		_cm_wave_initial_inbound = maxi(1, inbound_n)
		_cm_wave_start_intercepted = int(salvo_now.get("enemy_cm_intercepted", 0))
	elif cm_flight_now == 0 and _prev_cm_in_flight > 0:
		var destroyed_now: int = maxi(0, int(salvo_now.get("enemy_cm_intercepted", 0)) - _cm_wave_start_intercepted)
		var wave_total: int = maxi(destroyed_now, _cm_wave_initial_inbound)
		var still_in: int = maxi(0, wave_total - destroyed_now)
		var vox_id: String = _pick_intercept_report_voice(destroyed_now, wave_total, still_in)
		_audio.play_voice(vox_id, true)
		if still_in == 0 and destroyed_now > 0:
			_show_officer_callout("TACTICAL", "INTERCEPT COMPLETE — ALL %d HOSTILE MISSILES DESTROYED!" % destroyed_now, COLOR_FRIENDLY)
		elif destroyed_now == 0:
			_show_officer_callout("TACTICAL", "COUNTER-MISSILES MISSED — %d HOSTILE WARHEADS STILL INCOMING!" % wave_total, COLOR_ALERT)
		else:
			_show_officer_callout("TACTICAL", "INTERCEPTED %d / %d — %d STILL INCOMING!" % [destroyed_now, wave_total, still_in], COLOR_PREDICTION)
	_prev_cm_in_flight = cm_flight_now

	var ecm_tot: int = int(salvo_now.get("enemy_cm_total", 0))
	if ecm_tot > _prev_enemy_cm_total:
		_audio.play_option_ready()
		_audio.play_voice("tactical_enemy_cm", true)
		_show_officer_callout("TACTICAL", "HOSTILE COUNTER-FIRE — HEGEMONY INTERCEPTING OUR SALVO!", COLOR_PREDICTION)
	_prev_enemy_cm_total = ecm_tot

	var ecm_flight_now: int = int(salvo_now.get("enemy_cm_in_flight", 0))
	var ecm_wiped_salvo: bool = false
	if ecm_flight_now > 0 and _prev_ecm_in_flight == 0:
		_ecm_wave_start_hits = int(salvo_now.get("enemy_cm_hits", 0))
		_ecm_wave_initial_broadside = maxi(1, int(salvo_now.get("broadside_in_flight", 0)))
	elif ecm_flight_now == 0 and _prev_ecm_in_flight > 0:
		var lost_now: int = maxi(0, int(salvo_now.get("enemy_cm_hits", 0)) - _ecm_wave_start_hits)
		var still_tracking: int = int(salvo_now.get("broadside_in_flight", 0))
		var total_targeted: int = maxi(lost_now + still_tracking, _ecm_wave_initial_broadside)
		var ecm_vox: String = _pick_enemy_cm_report_voice(lost_now, still_tracking)
		_audio.play_voice(ecm_vox, true)
		if lost_now == 0:
			_show_officer_callout("TACTICAL", "ENEMY COUNTER-FIRE MISSED — ALL %d WARHEADS STILL TRACKING!" % maxi(1, still_tracking), COLOR_FRIENDLY)
		elif still_tracking == 0:
			ecm_wiped_salvo = true
			_show_officer_callout("TACTICAL", "BROADSIDE INTERCEPTED — ENEMY COUNTER-FIRE DESTROYED ALL %d MISSILES!" % lost_now, COLOR_ALERT)
		else:
			_show_officer_callout("TACTICAL", "ENEMY COUNTER-FIRE DOWNED %d / %d — %d WARHEADS STILL TRACKING!" % [lost_now, total_targeted, still_tracking], COLOR_PREDICTION)
	_prev_ecm_in_flight = ecm_flight_now

	# Friendly Launch Confirmations (Broadside, Strike, Counter-Missiles)
	var b_tot: int = int(salvo_now.get("broadside_total", 0))
	if b_tot > _prev_vox_broadside_total:
		_audio.play_voice("tac_broadside_away")
		_show_officer_callout("TACTICAL", "BROADSIDE AWAY — WARSPITE BIRDS HOT AND TRACKING!", COLOR_FRIENDLY)
	_prev_vox_broadside_total = b_tot

	var off_tot: int = int(salvo_now.get("offensive_total", 0))
	if off_tot > _prev_vox_off_total:
		_audio.play_voice("tac_strike_away")
		_show_officer_callout("TACTICAL", "STRIKE SALVO AWAY — GALLANT MISSILES IN THE PIPE!", COLOR_GHOST)
	_prev_vox_off_total = off_tot

	var cm_tot: int = int(salvo_now.get("counter_total", 0))
	if cm_tot > _prev_vox_cm_total:
		_audio.play_voice("tac_cm_away")
		_show_officer_callout("TACTICAL", "COUNTER-MISSILES AWAY — SPITFIRE ENGAGING INBOUND WAVE!", COLOR_PREDICTION)
	_prev_vox_cm_total = cm_tot

	# Enemy Battle-Damage Assessments (BDA)
	var dd_dead: bool = _mission_state.forward_wing_defeated
	if dd_dead and not _prev_vox_dd_defeated:
		_audio.play_voice("tac_bda_dd_killed", true)
		_show_officer_callout("TACTICAL", "DIRECT HITS — FORWARD DESTROYER WING DESTROYED!", COLOR_FRIENDLY)
	_prev_vox_dd_defeated = dd_dead

	var cl_state_now: String = _mission_state.get_cruiser_group_state_name()
	var b_in_flight: int = int(salvo_now.get("broadside_in_flight", 0))
	if cl_state_now == "DESTROYED" and _prev_vox_cruiser_state != "DESTROYED":
		_audio.cancel_voice("tac_bda_cl_flee")
		_audio.cancel_voice("tac_bda_cl_hit")
		_audio.play_voice("tac_bda_cl_killed", true)
		_show_officer_callout("TACTICAL", "REACTOR BREACHES CONFIRMED — HOSTILE BATTLECRUISERS DESTROYED!", COLOR_FRIENDLY)
	elif (
		not _flee_voice_announced
		and (cl_state_now == "HYPERED_OUT" or (cl_state_now == "DISENGAGING" and b_in_flight == 0))
	):
		_flee_voice_announced = true
		_audio.play_voice("tac_bda_cl_flee", true)
		_show_officer_callout("SENSORS", "HOSTILE CRUISERS BREAKING OFF — RUNNING FOR HYPER-LIMIT!", COLOR_PREDICTION)
	_prev_vox_cruiser_state = cl_state_now

	var b_hits: int = int(salvo_now.get("broadside_hits", 0))
	var b_misses: int = int(salvo_now.get("broadside_misses", 0))
	if b_hits > _prev_vox_broadside_hits and cl_state_now == "ACTIVE":
		_audio.play_voice("tac_bda_cl_hit")
		_show_officer_callout("TACTICAL", "CONFIRMED HITS ON HOSTILE CRUISERS (HULL %.0f%%)!" % _mission_state.cruiser_group_hull_hp, COLOR_FRIENDLY)
	elif not ecm_wiped_salvo and b_misses > _prev_vox_broadside_misses and b_hits == _prev_vox_broadside_hits and int(salvo_now.get("broadside_in_flight", 0)) == 0 and cl_state_now == "ACTIVE":
		_audio.play_voice("tac_bda_missed")
		_show_officer_callout("TACTICAL", "SALVO NEGATED — RAIDER DEFENSES STOPPED OUR WARHEADS!", COLOR_ALERT)
	_prev_vox_broadside_hits = b_hits
	_prev_vox_broadside_misses = b_misses

	# Friendly Warspite Damage Reports (Chief Engineer) & Clean Point-Defense Kill Report (Tactical)
	var imp_now: int = int(salvo_now.get("enemy_impacted", 0))
	var pd_now: int = int(salvo_now.get("enemy_pd_intercepted", 0))
	var enemy_in_now: int = int(salvo_now.get("enemy_inbound", 0))
	if enemy_in_now > 0 and _prev_vox_enemy_inbound == 0:
		_pd_wave_start_pd = pd_now
		_pd_wave_start_imp = imp_now
	var hull_now: float = _mission_state.warspite_hull_hp
	if hull_now < _prev_vox_hull_hp - 1.0:
		_audio.play_voice("eng_hit_hull", true)
		_show_officer_callout("ENGINEERING", "HULL BREACH — DIRECT HIT! HULL INTEGRITY %.0f%%!" % hull_now, COLOR_ALERT)
	elif imp_now > _prev_vox_enemy_impacted:
		var aspect_now: String = _mission_state.get_presented_aspect_name()
		var active_sw: float = (
			_mission_state.warspite_port_sidewall_hp if aspect_now == "PORT"
			else _mission_state.warspite_starboard_sidewall_hp
		)
		if active_sw <= 25.0:
			_audio.play_voice("eng_hit_sidewall_down", true)
			_show_officer_callout("ENGINEERING", "IMPACT! %s SIDEWALL CRITICAL (%.0f%%) — ROLL SHIP!" % [aspect_now, active_sw], COLOR_ALERT)
		else:
			_audio.play_voice("eng_hit_sidewall_ok", true)
			_show_officer_callout("ENGINEERING", "IMPACT! %s SIDEWALL HELD (%.0f%%)!" % [aspect_now, active_sw], COLOR_PREDICTION)
	elif enemy_in_now == 0 and _prev_vox_enemy_inbound > 0:
		var pd_kills: int = maxi(0, pd_now - _pd_wave_start_pd)
		var wave_hits: int = maxi(0, imp_now - _pd_wave_start_imp)
		if pd_kills > 0 and wave_hits == 0:
			_audio.play_voice("tac_pd_clear", true)
			_show_officer_callout(
				"TACTICAL",
				"POINT DEFENSE CLEAR — ALL %d INCOMING MISSILES DESTROYED!" % pd_kills,
				COLOR_FRIENDLY
			)
	_prev_vox_enemy_impacted = imp_now
	_prev_vox_enemy_inbound = enemy_in_now
	_prev_vox_hull_hp = hull_now

	var hail_info: Dictionary = _mission_state.get_hail_summary()
	var hail_state: String = hail_info.get("state", "IDLE")
	if hail_state != _prev_hail_state and hail_state in ["RESPONSE_RECEIVED", "NO_RESPONSE"]:
		_audio.play_comms_reply()
		_audio.play_voice("comms_hail_reply" if hail_state == "RESPONSE_RECEIVED" else "comms_no_response")
		var c_msg: String = (
			"INCOMING HAIL REPLY RECEIVED — CHECK FLAG COMMS"
			if hail_state == "RESPONSE_RECEIVED"
			else "NO RESPONSE ON HAIL CHANNELS"
		)
		_show_officer_callout("FLAG COMMS", c_msg, COLOR_GHOST)
	_prev_hail_state = hail_state

	var can_marines: bool = _mission_state.can_dispatch_marines()
	if can_marines and not _prev_can_marines:
		_audio.play_option_ready()
		_audio.play_voice("comms_boarding_ready", true)
		_show_officer_callout("FLAG COMMS", "HOSTILE CRUISER SURRENDERED — MARINE BOARDING READY", COLOR_PREDICTION)
	_prev_can_marines = can_marines

	var intel_now: bool = _mission_state.intel_captured
	if intel_now and not _prev_intel_captured:
		_audio.play_comms_reply()
		_audio.play_voice("comms_intel_hegemony", true)
		_show_officer_callout("FLAG COMMS", "INTEL CAPTURED — CONFIRMED VAELOR HEGEMONY NAVY (3RD RAIDER SQDN)!", COLOR_FRIENDLY)
	_prev_intel_captured = intel_now

	var can_orbit: bool = _mission_state.can_order_caledon_orbit()
	if can_orbit and not _prev_can_orbit:
		_audio.play_option_ready()
		_audio.play_voice("astro_orbit_ready")
		_show_officer_callout("ASTROGATOR", "SPACE CLEAR — CALEDON PRIME ORBITAL PLOT AVAILABLE", COLOR_FRIENDLY)
	_prev_can_orbit = can_orbit

	var can_cm: bool = _mission_state.can_fire_counter_missile()
	if can_cm and not _prev_can_cm and inbound_n > 0:
		_audio.play_option_ready()
		_audio.play_voice("tactical_cm_ready")
		if not new_launch_detected:
			_show_officer_callout("TACTICAL", "SPITFIRE COUNTER-MISSILE SOLUTION LOCKED", COLOR_PREDICTION)
	_prev_can_cm = can_cm and inbound_n > 0

	var can_off: bool = _mission_state.can_fire_offensive_salvo()
	var can_bs: bool = _mission_state.can_fire_warspite_broadside()
	if (can_off and not _prev_can_off) or (can_bs and not _prev_can_broadside):
		_audio.play_option_ready()
		var is_bs_new: bool = (can_bs and not _prev_can_broadside)
		_audio.play_voice("tactical_broadside_ready" if is_bs_new else "tactical_strike_ready")
		_show_officer_callout(
			"TACTICAL",
			"WARSPITE BROADSIDE SOLUTION READY" if is_bs_new else "GALLANT STRIKE SOLUTION READY",
			COLOR_GHOST
		)
	_prev_can_off = can_off
	_prev_can_broadside = can_bs

	var hp_sum: float = (
		_mission_state.warspite_hull_hp
		+ _mission_state.warspite_port_sidewall_hp
		+ _mission_state.warspite_starboard_sidewall_hp
	)
	if hp_sum < _prev_warspite_hp_sum - 0.1:
		var hull_drop: bool = _mission_state.warspite_hull_hp < _prev_vox_hull_hp - 0.5
		_hit_flash = 1.0
		_bridge_shake_timer = 0.58 if hull_drop else 0.36
		_bridge_shake_intensity = 7.5 if hull_drop else 3.8
		_audio.play_hull_impact(hull_drop)
	_prev_warspite_hp_sum = hp_sum

	# Subsystem damage / repair voice notifications (#2)
	if not _mission_state.last_damaged_subsystem.is_empty() and _mission_state.last_damaged_subsystem != _prev_damaged_subsys:
		_prev_damaged_subsys = _mission_state.last_damaged_subsystem
		if _prev_damaged_subsys == "reactor":
			_audio.play_voice("eng_subsys_reactor", true)
			_show_officer_callout("ENGINEERING", "SUBSYSTEM HIT — MAIN REACTOR BAFFLING DAMAGED!", COLOR_ALERT)
		elif _prev_damaged_subsys == "fire_control":
			_audio.play_voice("eng_subsys_fc", true)
			_show_officer_callout("ENGINEERING", "SUBSYSTEM HIT — FIRE-CONTROL ARRAY DAMAGED!", COLOR_ALERT)
	if not _mission_state.last_repaired_subsystem.is_empty() and _mission_state.last_repaired_subsystem != _prev_repaired_subsys:
		_prev_repaired_subsys = _mission_state.last_repaired_subsystem
		_audio.play_voice("eng_subsys_repaired")
		_show_officer_callout("ENGINEERING", "DAMAGE CONTROL — %s BACK ONLINE!" % _prev_repaired_subsys, COLOR_FRIENDLY)

	var eng_tripped: bool = _mission_state.reactor_overheated_tripped
	if eng_tripped and not _prev_reactor_tripped:
		_audio.play_option_ready()
		_audio.play_voice("eng_thermal_trip", true)
		_show_officer_callout("ENGINEERING", "THERMAL INTERLOCK — REACTOR OVERDRIVE TRIPPED OFFLINE!", COLOR_ALERT)
	_prev_reactor_tripped = eng_tripped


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
	if _mission_state != null:
		var t_override: float = -1.0
		if _combat_controller != null and _combat_controller.engine != null:
			t_override = float(_combat_controller.engine.sim_time)
		_mission_state.add_cic_log(station, message, "INFO", t_override)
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
		elif event.ctrl_pressed and event.shift_pressed and event.keycode == KEY_1:
			_dev_trigger_victory(false)
		elif event.ctrl_pressed and event.shift_pressed and event.keycode == KEY_2:
			_dev_trigger_victory(true)


func _dev_trigger_victory(with_intel: bool) -> void:
	if _combat_controller != null:
		var CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
		if _combat_controller.mission_id == "M06":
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
		return
	if _mission_state.is_ghost_trail():
		_mission_state.gamma_unmasked = true
		_mission_state.gamma_boarded = with_intel
		_mission_state.intel_captured = with_intel
		_mission_state.mission_outcome = (
			Mission01BridgeState.MissionOutcome.VICTORY
			if with_intel
			else Mission01BridgeState.MissionOutcome.ESCAPED
		)
		_debrief_shown = true
		_paused = true
		_pause_button.text = "RESUME"
		_show_debriefing()
		return
	if _mission_state.is_operation_starfall():
		_mission_state.anvil_station_destroyed = with_intel
		_mission_state.hyper_limit_reached = true
		_mission_state.mission_outcome = (
			Mission01BridgeState.MissionOutcome.VICTORY
			if with_intel
			else Mission01BridgeState.MissionOutcome.ESCAPED
		)
		_debrief_shown = true
		_paused = true
		_pause_button.text = "RESUME"
		_show_debriefing()
		return
	# Use SURRENDERED / HYPERED_OUT so 3D CinematicActionWindow doesn't Voronoi-shatter 4 ships on the same frame as opening the video modal!
	_mission_state.cruiser_group_state = (
		Mission01BridgeState.CruiserGroupState.SURRENDERED
		if with_intel
		else Mission01BridgeState.CruiserGroupState.HYPERED_OUT
	)
	_mission_state.caledon_orbit_achieved = true
	_mission_state.intel_captured = with_intel
	_mission_state.mission_outcome = Mission01BridgeState.MissionOutcome.VICTORY
	_debrief_shown = true
	_paused = true
	_pause_button.disabled = false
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
	if camp != null:
		camp.active_mission_id = mission_id
	_close_sector_map()
	if mission_id == "mission_01" or mission_id == "mission_02a" or mission_id == "mission_02b" or mission_id == "mission_03" or mission_id == "mission_04" or mission_id == "mission_05" or mission_id == "mission_06":
		_restart_mission()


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
	_mission_title_label = _make_label(_mission_state.mission_data.title, 11, COLOR_MUTED)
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

	for contact_id in ["ghost", "convoy_alpha", "convoy_beta", "destroyers", "cruisers"]:
		var contact: Dictionary = _mission_state.get_contact_definition(contact_id)
		var button: Button = _make_button(
			"%s\n%.1f lm  ·  %s" % [
				contact["title"],
				contact["range_light_minutes"],
				contact["quality"]
			],
			COLOR_GHOST if contact_id == "ghost" else COLOR_ENEMY
		)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.y = 44.0
		button.visible = false
		button.pressed.connect(_on_target_clicked.bind(contact_id))
		_contacts_list_box.add_child(button)
		_contact_buttons[contact_id] = button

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
		"HOLOTANK  /  %s SYSTEM" % _mission_state.star_system_data.system_name.to_upper(),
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
	_holotank.set_mission_state(_mission_state)
	_holotank.contact_clicked.connect(_on_target_clicked)
	_holotank.intercept_option_clicked.connect(_order_intercept_course)
	_holotank.waypoint_plotted.connect(_plot_custom_waypoint)
	_holotank.map_mode_changed.connect(_on_holotank_map_mode_changed)
	column.add_child(_holotank)

	# Floating 1-line Live Bridge Officer Callout Strip inside the Holotank top-right/center
	_callout_panel = PanelContainer.new()
	_callout_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout_panel.anchor_left = 0.28
	_callout_panel.anchor_right = 0.98
	_callout_panel.anchor_top = 0.0
	_callout_panel.anchor_bottom = 0.0
	_callout_panel.offset_top = 10.0
	_callout_panel.offset_bottom = 38.0
	_callout_panel.visible = false
	var callout_row: HBoxContainer = HBoxContainer.new()
	callout_row.add_theme_constant_override("separation", 8)
	callout_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout_panel.add_child(callout_row)
	_callout_station_label = _make_label("[SENSORS]", 11, COLOR_GHOST)
	_callout_station_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	callout_row.add_child(_callout_station_label)
	_callout_msg_label = _make_label("", 11, COLOR_TEXT)
	_callout_msg_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_callout_msg_label.clip_text = true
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

	# --- TACTICAL STATION ---
	var tactical_view: VBoxContainer = _make_station_view()
	tactical_view.add_child(_make_label("ONGOING ACTIONS & READINESS", 10, COLOR_MUTED))
	_tactical_pd_label = _make_label("", 11, COLOR_FRIENDLY)
	_tactical_pd_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tactical_view.add_child(_tactical_pd_label)

	var tac_div_1: HSeparator = HSeparator.new()
	tactical_view.add_child(tac_div_1)
	tactical_view.add_child(_make_label("TARGET FIRE CONTROL  (RULE-BASED)", 10, COLOR_MUTED))
	_tactical_target_label = _make_label("Select a hostile contact on the left or Holotank.", 11, COLOR_PREDICTION)
	_tactical_target_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tactical_view.add_child(_tactical_target_label)

	_tactical_options_box = VBoxContainer.new()
	_tactical_options_box.add_theme_constant_override("separation", 6)
	tactical_view.add_child(_tactical_options_box)

	_tot_salvo_button = _make_button("FIRE TIME-ON-TARGET SALVO (+18% HIT)", COLOR_PREDICTION)
	_tot_salvo_button.tooltip_text = "Synchronizes Warspite broadside + an extra magazine charge into a simultaneous 8-missile PD-saturation strike (+18% hit chance)."
	_tot_salvo_button.pressed.connect(_fire_tot_salvo)
	tactical_view.add_child(_tot_salvo_button)
	_tot_salvo_status = _make_label("", 10, COLOR_MUTED)
	_tot_salvo_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tactical_view.add_child(_tot_salvo_status)

	var tac_div_2: HSeparator = HSeparator.new()
	tactical_view.add_child(tac_div_2)
	tactical_view.add_child(_make_label("MISSILE DEFENSE  (RANS SPITFIRE)", 10, COLOR_MUTED))
	_counter_magazine_label = _make_label("", 10, COLOR_FRIENDLY)
	_counter_magazine_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tactical_view.add_child(_counter_magazine_label)
	_counter_missile_status = _make_label("", 11, COLOR_MUTED)
	_counter_missile_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tactical_view.add_child(_counter_missile_status)
	_counter_missile_button = _make_button("FIRE COUNTER-MISSILE", COLOR_ALERT)
	_counter_missile_button.pressed.connect(_fire_counter_missile)
	_counter_missile_button.mouse_entered.connect(
		func() -> void:
			if _holotank != null and not _mission_state.get_reported_inbound_enemy_missiles().is_empty():
				_holotank.set_selected_contact("inbound_salvo")
	)
	_counter_missile_button.mouse_exited.connect(
		func() -> void:
			if _holotank != null and _selected_contact != "inbound_salvo":
				_holotank.set_selected_contact(_selected_contact)
	)
	tactical_view.add_child(_counter_missile_button)
	column.add_child(tactical_view)
	_station_views["TACTICAL"] = tactical_view

	# --- EW STATION ---
	var ew_view: VBoxContainer = _make_station_view()
	ew_view.add_child(_make_label("SENSOR & EMISSION STATUS", 10, COLOR_MUTED))
	_ew_status_label = _make_label("", 11, COLOR_GHOST)
	_ew_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ew_view.add_child(_ew_status_label)
	_ew_breakdown_label = _make_label("", 11, COLOR_TEXT)
	_ew_breakdown_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ew_view.add_child(_ew_breakdown_label)
	var ew_note: Label = _make_label(
		"Active radar boosts track quality and hit chance, but exposes task group emissions to enemy counter-EW after light delay.",
		10,
		COLOR_MUTED
	)
	ew_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ew_view.add_child(ew_note)
	var ew_div: HSeparator = HSeparator.new()
	ew_view.add_child(ew_div)
	ew_view.add_child(_make_label("EW ORDERS", 10, COLOR_MUTED))
	_sensor_mode_button = _make_button("ENABLE ACTIVE SENSORS", COLOR_GHOST)
	_sensor_mode_button.pressed.connect(_toggle_sensor_mode)
	ew_view.add_child(_sensor_mode_button)

	var decoy_div: HSeparator = HSeparator.new()
	ew_view.add_child(decoy_div)
	ew_view.add_child(_make_label("GHOST / DECOY DRONES", 10, COLOR_MUTED))
	_ew_decoy_button = _make_button("DEPLOY DECOY DRONE (2/2)", COLOR_GHOST)
	_ew_decoy_button.tooltip_text = "Launches a false-flagship gravity decoy for 45s (+25% effective PD/evasion against incoming missiles)."
	_ew_decoy_button.pressed.connect(_deploy_ew_decoy)
	ew_view.add_child(_ew_decoy_button)
	_ew_decoy_status = _make_label("2/2 decoy drones ready in launch racks.", 10, COLOR_MUTED)
	_ew_decoy_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ew_view.add_child(_ew_decoy_status)

	var scan_div: HSeparator = HSeparator.new()
	ew_view.add_child(scan_div)
	_ew_scan_button = _make_button("SPECTRE: SCAN TRANSPONDER", COLOR_PREDICTION)
	_ew_scan_button.tooltip_text = "RANS Spectre directional transponder scan (<=4.0 lm) to verify civilian convoys and unmask cloned IDs."
	_ew_scan_button.pressed.connect(_scan_selected_transponder)
	ew_view.add_child(_ew_scan_button)
	_ew_scan_status = _make_label("", 10, COLOR_MUTED)
	_ew_scan_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ew_view.add_child(_ew_scan_status)

	column.add_child(ew_view)
	_station_views["EW"] = ew_view

	# --- ASTROGATOR STATION ---
	var astro_view: VBoxContainer = _make_station_view()
	astro_view.add_child(_make_label("SHIP ATTITUDE & ASPECT", 10, COLOR_MUTED))
	_defense_aspect_label = _make_label("", 11, COLOR_ALERT)
	_defense_aspect_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	astro_view.add_child(_defense_aspect_label)
	_astrogator_order_label = _make_label("", 10, COLOR_MUTED)
	_astrogator_order_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	astro_view.add_child(_astrogator_order_label)
	var astro_div: HSeparator = HSeparator.new()
	astro_view.add_child(astro_div)
	astro_view.add_child(_make_label("ROLL / ORIENTATION ORDERS", 10, COLOR_MUTED))
	_port_sidewall_button = _make_button("PRESENT PORT SIDEWALL", COLOR_FRIENDLY)
	_port_sidewall_button.pressed.connect(
		_order_present_aspect.bind(Mission01BridgeState.PresentedAspect.PORT)
	)
	astro_view.add_child(_port_sidewall_button)
	_starboard_sidewall_button = _make_button("PRESENT STARBOARD SIDEWALL", COLOR_FRIENDLY)
	_starboard_sidewall_button.pressed.connect(
		_order_present_aspect.bind(Mission01BridgeState.PresentedAspect.STARBOARD)
	)
	astro_view.add_child(_starboard_sidewall_button)

	var intercept_div: HSeparator = HSeparator.new()
	astro_view.add_child(intercept_div)
	astro_view.add_child(_make_label("ASTROGATOR INTERCEPT PLOTS", 10, COLOR_MUTED))
	var plot_hint: Label = _make_label(
		"Hover enemy contacts on the Holotank to see their light-delayed probable courses & matching intercept plots. Click a plot to commit.",
		10,
		COLOR_GHOST
	)
	plot_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	astro_view.add_child(plot_hint)
	_intercept_status_label = _make_label("", 10, COLOR_MUTED)
	_intercept_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	astro_view.add_child(_intercept_status_label)

	var intercept_specs: Array[Dictionary] = [
		{
			"course": Mission01BridgeState.InterceptCourse.BROADSIDE_CLOSURE,
			"id": "BROADSIDE_CLOSURE",
			"text": "OPT 1: OBLIQUE BROADSIDE INTERCEPT (REC)",
			"color": COLOR_GHOST,
			"tip": "Curved approach keeping Sidewall angled to cruisers & broadsides unmasked; +10% lateral PD evasion."
		},
		{
			"course": Mission01BridgeState.InterceptCourse.FLANK_INTERCEPT,
			"id": "FLANK_INTERCEPT",
			"text": "OPT 2: HIGH-G DIRECT INTERCEPT",
			"color": COLOR_ALERT,
			"tip": "Fastest closure into energy range; exposes FORE throat during initial sprint."
		},
		{
			"course": Mission01BridgeState.InterceptCourse.HOLD_COURSE,
			"id": "HOLD_COURSE",
			"text": "OPT 3: DEFENSIVE STAND-OFF",
			"color": COLOR_FRIENDLY,
			"tip": "Holds lateral stand-off to bleed enemy missile fuel endurance & maximize CM window."
		}
	]
	for spec in intercept_specs:
		var btn: Button = _make_button(spec["text"], spec["color"])
		btn.tooltip_text = spec["tip"]
		btn.pressed.connect(_order_intercept_course.bind(spec["course"]))
		btn.mouse_entered.connect(
			func() -> void: _holotank.set_intercept_preview(true, spec["id"])
		)
		btn.mouse_exited.connect(
			func() -> void: _holotank.set_intercept_preview(_selected_station == "ASTROGATOR", "")
		)
		astro_view.add_child(btn)
		_intercept_buttons[spec["course"]] = btn

	var hyper_div: HSeparator = HSeparator.new()
	astro_view.add_child(hyper_div)
	astro_view.add_child(_make_label("GRAV-DRIVE STEALTH (EMCON)", 10, COLOR_MUTED))
	_grav_drive_button = _make_button("GO DARK (DROP GRAV-DRIVE / BALLISTIC)", COLOR_GHOST)
	_grav_drive_button.tooltip_text = "Shut down gravity wedges to drift silently on ballistic inertia (invisible outside 0.45 lm; sidewalls & thrust offline). Powering back up takes 6 minutes (360s)."
	_grav_drive_button.pressed.connect(_toggle_grav_drive)
	astro_view.add_child(_grav_drive_button)
	_grav_drive_status = _make_label("", 10, COLOR_MUTED)
	_grav_drive_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	astro_view.add_child(_grav_drive_status)

	var orbit_div: HSeparator = HSeparator.new()
	astro_view.add_child(orbit_div)
	astro_view.add_child(_make_label("MISSION ORBIT & ESCAPE", 10, COLOR_MUTED))
	_caledon_orbit_button = _make_button("PLOT ORBIT: CALEDON PRIME", COLOR_FRIENDLY)
	_caledon_orbit_button.tooltip_text = "Available once enemy cruisers are neutralized and space is clear. Auto-warps to Caledon Prime orbit to complete the diplomatic mission."
	_caledon_orbit_button.pressed.connect(
		_order_intercept_course.bind(Mission01BridgeState.InterceptCourse.ORBIT_CALEDON)
	)
	astro_view.add_child(_caledon_orbit_button)

	_hyper_out_button = _make_button("HYPER OUT  (ESCAPE TO BORDER)", COLOR_PREDICTION)
	_hyper_out_button.tooltip_text = "Plot escape course to the system Hyper-Limit. Auto-warps if enemy cannot intercept; exposes AFT throat."
	_hyper_out_button.pressed.connect(
		_order_intercept_course.bind(Mission01BridgeState.InterceptCourse.HYPER_OUT)
	)
	_hyper_out_button.mouse_entered.connect(
		func() -> void: _holotank.set_intercept_preview(_selected_station == "ASTROGATOR", "HYPER_OUT")
	)
	_hyper_out_button.mouse_exited.connect(
		func() -> void: _holotank.set_intercept_preview(_selected_station == "ASTROGATOR", "")
	)
	astro_view.add_child(_hyper_out_button)

	column.add_child(astro_view)
	_station_views["ASTROGATOR"] = astro_view

	# --- FLAG COMMS STATION ---
	var comms_view: VBoxContainer = _make_station_view()
	comms_view.add_child(_make_label("SUBORDINATE ESCORT DIVISION", 10, COLOR_MUTED))
	_flag_comms_status_label = _make_label("", 11, COLOR_TEXT)
	_flag_comms_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	comms_view.add_child(_flag_comms_status_label)
	var comms_note: Label = _make_label(
		"Establishing the escort screen positions RANS Spitfire and RANS Gallant ahead of Warspite, adding +35% Point Defense interception.",
		10,
		COLOR_MUTED
	)
	comms_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	comms_view.add_child(comms_note)
	var comms_div: HSeparator = HSeparator.new()
	comms_view.add_child(comms_div)
	comms_view.add_child(_make_label("FLEET C2 ORDERS", 10, COLOR_MUTED))
	_screen_order_button = _make_button("ORDER ESCORT SCREEN", COLOR_FRIENDLY)
	_screen_order_button.pressed.connect(_issue_escort_screen_order)
	comms_view.add_child(_screen_order_button)

	var hail_div: HSeparator = HSeparator.new()
	comms_view.add_child(hail_div)
	comms_view.add_child(_make_label("CONTACT HAILING  (LIGHT-SPEED RTT)", 10, COLOR_MUTED))
	_hail_contact_button = _make_button("HAIL SELECTED CONTACT", COLOR_GHOST)
	_hail_contact_button.pressed.connect(_hail_selected_contact)
	comms_view.add_child(_hail_contact_button)
	_hail_status_label = _make_label("", 10, COLOR_MUTED)
	_hail_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	comms_view.add_child(_hail_status_label)
	_hail_response_label = _make_label("", 10, COLOR_TEXT)
	_hail_response_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	comms_view.add_child(_hail_response_label)

	var board_div: HSeparator = HSeparator.new()
	comms_view.add_child(board_div)
	comms_view.add_child(_make_label("MARINE BOARDING & INTELLIGENCE", 10, COLOR_MUTED))
	_marine_boarding_button = _make_button("DISPATCH MARINE BOARDING SHUTTLE", COLOR_PREDICTION)
	_marine_boarding_button.pressed.connect(_dispatch_marine_boarding)
	comms_view.add_child(_marine_boarding_button)
	_marine_boarding_label = _make_label("", 10, COLOR_MUTED)
	_marine_boarding_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	comms_view.add_child(_marine_boarding_label)

	var stress_div: HSeparator = HSeparator.new()
	comms_view.add_child(stress_div)
	var stress_hdr: HBoxContainer = HBoxContainer.new()
	var st_title: Label = _make_label("BRIDGE CREW STRESS", 10, COLOR_MUTED)
	st_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stress_hdr.add_child(st_title)
	_stress_label = _make_label("0% (CALM)", 10, COLOR_FRIENDLY)
	stress_hdr.add_child(_stress_label)
	comms_view.add_child(stress_hdr)
	_stress_bar = ProgressBar.new()
	_stress_bar.min_value = 0.0
	_stress_bar.max_value = 100.0
	_stress_bar.show_percentage = false
	_stress_bar.custom_minimum_size = Vector2(0.0, 6.0)
	comms_view.add_child(_stress_bar)
	_composure_button = _make_button("XO RALLY: STEADY BRIDGE (-32% STRESS)", COLOR_FRIENDLY)
	_composure_button.tooltip_text = "High stress slows bridge order execution (up to 8.3s). XO rally steadies the crew immediately (75s cooldown)."
	_composure_button.pressed.connect(_order_crew_composure)
	comms_view.add_child(_composure_button)

	column.add_child(comms_view)
	_station_views["FLAG COMMS"] = comms_view

	# --- ENGINEERING STATION ---
	var eng_view: VBoxContainer = _make_station_view()
	eng_view.add_child(_make_label("RANS WARSPITE INTEGRITY", 10, COLOR_MUTED))
	_defense_status_label = _make_label("", 11, COLOR_FRIENDLY)
	_defense_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	eng_view.add_child(_defense_status_label)
	_engineering_outcome_label = _make_label("", 10, COLOR_MUTED)
	_engineering_outcome_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	eng_view.add_child(_engineering_outcome_label)

	var eng_div_1: HSeparator = HSeparator.new()
	eng_view.add_child(eng_div_1)
	var heat_hdr: HBoxContainer = HBoxContainer.new()
	var heat_title: Label = _make_label("REACTOR THERMAL LOAD", 10, COLOR_MUTED)
	heat_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heat_hdr.add_child(heat_title)
	_eng_heat_label = _make_label("0%", 10, COLOR_FRIENDLY)
	heat_hdr.add_child(_eng_heat_label)
	eng_view.add_child(heat_hdr)
	_eng_heat_bar = ProgressBar.new()
	_eng_heat_bar.min_value = 0.0
	_eng_heat_bar.max_value = 100.0
	_eng_heat_bar.show_percentage = false
	_eng_heat_bar.custom_minimum_size = Vector2(0.0, 6.0)
	eng_view.add_child(_eng_heat_bar)

	var eng_div_2: HSeparator = HSeparator.new()
	eng_view.add_child(eng_div_2)
	eng_view.add_child(_make_label("CHIEF ENGINEER ORDERS", 10, COLOR_MUTED))

	_eng_sw_boost_btn = _make_button("SIDEWALL CAPACITOR BOOST", COLOR_GHOST)
	_eng_sw_boost_btn.tooltip_text = "Routes emergency capacitor charge (+37.5 HP over 30s) into the presented sidewall. Adds +26% reactor heat; 90s cooldown."
	_eng_sw_boost_btn.pressed.connect(_order_sidewall_boost)
	eng_view.add_child(_eng_sw_boost_btn)
	_eng_sw_boost_status = _make_label("", 10, COLOR_MUTED)
	_eng_sw_boost_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	eng_view.add_child(_eng_sw_boost_status)

	_eng_dc_btn = _make_button("DISPATCH DAMAGE CONTROL", COLOR_FRIENDLY)
	_eng_dc_btn.tooltip_text = "Field-patches hull breaches up to 85% integrity (+0.38 HP/s). Slight thermal load while active."
	_eng_dc_btn.pressed.connect(_toggle_damage_control)
	eng_view.add_child(_eng_dc_btn)
	_eng_dc_status = _make_label("", 10, COLOR_MUTED)
	_eng_dc_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	eng_view.add_child(_eng_dc_status)

	_eng_tube_repair_btn = _make_button("REPAIR MISSILE TUBES", COLOR_ALERT)
	_eng_tube_repair_btn.tooltip_text = "Dispatches ordnance repair crews to restore missile launch tubes knocked out by sidewall breaches."
	_eng_tube_repair_btn.pressed.connect(_toggle_tube_repair)
	_eng_tube_repair_btn.visible = false
	eng_view.add_child(_eng_tube_repair_btn)
	_eng_tube_repair_status = _make_label("", 10, COLOR_ALERT)
	_eng_tube_repair_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_eng_tube_repair_status.visible = false
	eng_view.add_child(_eng_tube_repair_status)

	_eng_overdrive_btn = _make_button("REACTOR OVERDRIVE: OFF", COLOR_PREDICTION)
	_eng_overdrive_btn.tooltip_text = "Boosts flagship thrust (+25%) and close-range laser output (+30%). Builds reactor heat; auto-trips at 95%."
	_eng_overdrive_btn.pressed.connect(_toggle_reactor_overdrive)
	eng_view.add_child(_eng_overdrive_btn)
	_eng_overdrive_status = _make_label("", 10, COLOR_MUTED)
	_eng_overdrive_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	eng_view.add_child(_eng_overdrive_status)

	var sub_div: HSeparator = HSeparator.new()
	eng_view.add_child(sub_div)
	eng_view.add_child(_make_label("SUBSYSTEMS & DC PRIORITY", 10, COLOR_MUTED))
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
		var slbl: Label = _make_label(sname + ": 100%", 10, COLOR_FRIENDLY)
		slbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		srow.add_child(slbl)
		_subsys_labels[skey] = slbl
		var pbtn: Button = _make_button("DC", COLOR_GHOST)
		pbtn.custom_minimum_size = Vector2(48.0, 22.0)
		pbtn.pressed.connect(_set_dc_priority.bind(skey))
		srow.add_child(pbtn)
		_dc_prio_buttons[skey] = pbtn
		eng_view.add_child(srow)

	column.add_child(eng_view)
	_station_views["ENGINEERING"] = eng_view


func _make_station_view() -> VBoxContainer:
	var view: VBoxContainer = VBoxContainer.new()
	view.add_theme_constant_override("separation", 7)
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.visible = false
	return view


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
		else (_mission_state.get_mission_id() if _mission_state != null else "mission_01")
	)
	var modal = SubspaceBriefingScript.new(mid)
	_briefing_overlay = modal
	add_child(_briefing_overlay)
	modal.command_assumed.connect(_begin_mission)
	modal.start_briefing(_audio != null and _audio.is_muted())


func _build_starfall_briefing_modal() -> Control:
	var overlay: Control = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(_make_modal_backdrop())

	var center_box: CenterContainer = CenterContainer.new()
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center_box)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(760.0, 440.0)
	card.add_theme_stylebox_override("panel", _make_style(Color(0.028, 0.052, 0.088, 0.98), COLOR_ALERT, 10, 18))
	center_box.add_child(card)

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)

	col.add_child(_make_label("ENCRYPTED SUBSPACE DIRECTIVE  ·  HOME FLEET COMMAND", 11, COLOR_ALERT))
	col.add_child(_make_label("MISSION 02A: OPERATION STARFALL — TARSIS REACH", 18, COLOR_TEXT))

	var body: Label = _make_label(
		"Nav-cores captured by your Marines in Caledon confirm Vaelor's 3rd Raider Squadron is supplied from a clandestine orbital drydock—Depot 09 (Anvil Station)—orbiting Tarsis IV.\n\n"
		+ "REINFORCEMENTS ASSIGNED:\n"
		+ "• RANS Spectre (FF-19, Scout Frigate): Equipped with 3× Ghost Decoy Drones to spoof Vaelor picket destroyers.\n"
		+ "• RANS Warspite (CL-14): Refitted with External Missile Pod racks (5 salvos total) for heavy Time-on-Target strikes.\n\n"
		+ "TACTICAL ORDERS:\n"
		+ "1. EMCON STEALTH: You translate across the 15.2 lm hyper-limit on PASSIVE sensors. Stay passive or deploy Spectre's Ghost Decoy Drone to slip past the VHN Picket Destroyers.\n"
		+ "2. COLD-START WINDOW: Going Active Radar or opening fire trips the Tarsis Alarm—starting VHN Hammerfall's 06:00 cold-start spool-up and a 20:00 countdown until VHN Battlecruiser reinforcements arrive.\n"
		+ "3. PRIMARY OBJECTIVE: Destroy Depot 09 (Anvil Station), then plot HYPER OUT and cross the hyper-limit intact.",
		12,
		COLOR_TEXT
	)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(body)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	var start_btn: Button = _make_button("ASSUME COMMAND — COMMENCE RAID", COLOR_FRIENDLY)
	start_btn.custom_minimum_size = Vector2(260.0, 40.0)
	start_btn.pressed.connect(_begin_mission)
	btn_row.add_child(start_btn)
	col.add_child(btn_row)
	return overlay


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
	var m_tag: String = "OPERATION STARFALL" if _mission_state.is_operation_starfall() else "MISSION 01"
	if _combat_controller != null:
		var bm_raw: String = str(_combat_controller.mission_id)
		m_tag = ("MISSION " + bm_raw.substr(1)) if bm_raw.begins_with("M") else bm_raw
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
		var dk_id: String = "MISSION 01"
		if _combat_controller != null:
			var dk_raw: String = str(_combat_controller.mission_id)
			dk_id = ("MISSION " + dk_raw.substr(1)) if dk_raw.begins_with("M") else dk_raw
		elif _mission_state != null and _mission_state.is_operation_starfall():
			dk_id = "MISSION 02A"
		elif _mission_state != null and _mission_state.is_ghost_trail():
			dk_id = "MISSION 02B"
		_debrief_kicker_label.text = "AFTER-ACTION DEBRIEFING  ·  " + dk_id
	if _pause_button != null:
		_pause_button.disabled = true
		_pause_button.text = "ENDED"
	if _combat_controller != null:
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
			if _combat_controller.mission_id == "M06":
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
			if _combat_controller.mission_id == "M06" and out_str == "VICTORY" and _victory_comm_overlay.has_method("start_twilight_debrief_call"):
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
		return
	var info: Dictionary = _mission_state.get_debriefing_summary()
	_debrief_header_button.visible = true
	var camp: Node = get_node_or_null("/root/CampaignState")
	var is_starfall: bool = _mission_state.is_operation_starfall()
	var is_ghost_trail: bool = _mission_state.is_ghost_trail()
	if camp != null:
		if is_starfall:
			camp.record_mission_02a_result(
				info["mission_outcome"],
				_mission_state.anvil_station_destroyed,
				_mission_state.hammerfall_undocked,
				info["sim_time_seconds"]
			)
		elif is_ghost_trail:
			camp.record_mission_02b_result(
				info["mission_outcome"],
				_mission_state.gamma_boarded,
				_mission_state.neutral_roe_violation,
				info["sim_time_seconds"]
			)
		else:
			camp.record_mission_01_result(
				info["mission_outcome"],
				_mission_state.intel_captured,
				info["sim_time_seconds"]
			)
	var is_victory: bool = info["mission_outcome"] == "VICTORY"
	var is_escaped: bool = info["mission_outcome"] == "ESCAPED"
	if is_ghost_trail:
		if is_victory and _mission_state.gamma_boarded:
			_debrief_title_label.text = "GHOST TRAIL — DECISIVE VICTORY (NAV-CORE CAPTURED)"
			_debrief_title_label.add_theme_color_override("font_color", COLOR_FRIENDLY)
		elif is_victory:
			_debrief_title_label.text = "GHOST TRAIL — TACTICAL VICTORY (PARTIAL INTEL)"
			_debrief_title_label.add_theme_color_override("font_color", COLOR_PREDICTION)
		elif is_escaped:
			_debrief_title_label.text = "GHOST TRAIL — FAILED INTERDICTION"
			_debrief_title_label.add_theme_color_override("font_color", COLOR_ALERT)
		else:
			_debrief_title_label.text = "GHOST TRAIL FAILED — RANS WARSPITE DESTROYED"
			_debrief_title_label.add_theme_color_override("font_color", COLOR_ALERT)
		_debrief_body_label.text = (
			"ENGAGEMENT TIME:  T+%s\n"
			+ "CONVOY GAMMA (Q-SHIP):  %s\n"
			+ "NEUTRAL ROE COMPLIANCE:  %s\n"
			+ "FLAGSHIP INTEGRITY:  Hull %.0f%%  ·  Port SW %.0f%%  ·  Starboard SW %.0f%%\n\n"
			+ "CAMPAIGN OUTCOME:\n%s"
		) % [
			_format_duration(info["sim_time_seconds"]),
			"BOARDED — LIVE NAV-CORE EXTRACTED" if _mission_state.gamma_boarded else ("DESTROYED — WRECKAGE SALVAGED" if is_victory else "ESCAPED TO OAKHAVEN"),
			"ZERO NEUTRAL CASUALTIES" if not _mission_state.neutral_roe_violation else "ROE VIOLATION (-1 RANS POLITICAL WILL)",
			info["hull_hp"],
			info["port_sidewall_hp"],
			info["starboard_sidewall_hp"],
			(
				"• Vaelor Hegemony unmasked! Unlocked reinforced Operation Starfall in Tarsis Reach (+1 VHN Political Will)."
				if is_victory
				else "• Raider supply trail lost — Vaelor prepares a surprise offensive into Vespera."
			)
		]
		if is_instance_valid(_victory_comm_overlay) and _victory_comm_overlay.has_method("stop_call"):
			_victory_comm_overlay.stop_call()
		_debriefing_overlay.visible = true
		return
	if is_starfall:
		if is_victory:
			_debrief_title_label.text = "OPERATION STARFALL — DECISIVE VICTORY"
			_debrief_title_label.add_theme_color_override("font_color", COLOR_FRIENDLY)
		elif is_escaped:
			_debrief_title_label.text = "OPERATION STARFALL — RAID ABORTED (EXTRACTED)"
			_debrief_title_label.add_theme_color_override("font_color", COLOR_PREDICTION)
		else:
			_debrief_title_label.text = "OPERATION STARFALL FAILED — RANS WARSPITE DESTROYED"
			_debrief_title_label.add_theme_color_override("font_color", COLOR_ALERT)
		var strategic_impact: String = (
			"\n\nSTRATEGIC CAMPAIGN IMPACT:\n"
			+ "• Vaelor Hegemony Industrial Capacity: -2 (Depot 09 drydock destroyed)\n"
			+ "• Vaelor Hegemony Economic Output: -1 (Raider pod stockpile vaporized)"
			if is_victory
			else "\n\nSTRATEGIC CAMPAIGN IMPACT:\n• Anvil Station remains operational — no Vaelor industrial penalty."
		)
		_debrief_body_label.text = (
			"ENGAGEMENT TIME:  T+%s\n"
			+ "DEPOT 09 (ANVIL STATION):  %s\n"
			+ "VHN HAMMERFALL:  %s\n"
			+ "VHN RELIEF SQUADRON:  %s\n"
			+ "FLAGSHIP INTEGRITY:  Hull %.0f%%  ·  Port SW %.0f%%  ·  Starboard SW %.0f%%\n\n"
			+ "SALVO & DEFENSE BREAKDOWN:\n"
			+ "• Hostile Missiles Launched:  %d  (CM: %d  ·  PD: %d  ·  Impacts: %d)\n"
			+ "• Warspite Pod / Broadsides Fired:  %d / %d\n"
			+ "• Spitfire CM Salvos Fired:  %d / %d  ·  Gallant Strikes:  %d / %d"
			+ strategic_impact
		) % [
			_format_duration(info["sim_time_seconds"]),
			"DESTROYED" if _mission_state.anvil_station_destroyed else ("DAMAGED (%.0f HP)" % _mission_state.cruiser_group_hull_hp),
			"UNDOCKED & ENGAGED" if _mission_state.hammerfall_undocked else "CAUGHT COLD IN SLIPWAY",
			"TRANSLATED AT HYPER-LIMIT" if _mission_state.relief_squadron_arrived else "EVADED BEFORE ARRIVAL",
			info["hull_hp"],
			info["port_sidewall_hp"],
			info["starboard_sidewall_hp"],
			info["enemy_total"],
			info["enemy_cm_intercepted"],
			info["enemy_pd_intercepted"],
			info["enemy_impacted"],
			info["warspite_salvos_used"],
			info["warspite_salvos_max"],
			info["counter_salvos_used"],
			info["counter_salvos_max"],
			info["offensive_salvos_used"],
			info["offensive_salvos_max"]
		]
		if (is_victory or is_escaped) and is_instance_valid(_victory_comm_overlay) and _victory_comm_overlay.has_method("start_starfall_debrief_call"):
			_debriefing_overlay.visible = false
			_victory_comm_overlay.start_starfall_debrief_call(
				is_victory,
				_debrief_body_label.text,
				_audio != null and _audio.is_muted()
			)
		else:
			if is_instance_valid(_victory_comm_overlay) and _victory_comm_overlay.has_method("stop_call"):
				_victory_comm_overlay.stop_call()
			_debriefing_overlay.visible = true
		return
	if is_victory:
		_debrief_title_label.text = "MISSION ACCOMPLISHED — RAIDERS RETREATING"
		_debrief_title_label.add_theme_color_override("font_color", COLOR_FRIENDLY)
	elif is_escaped:
		_debrief_title_label.text = "HYPER-TRANSLATION COMPLETE — TASK GROUP ESCAPED"
		_debrief_title_label.add_theme_color_override("font_color", COLOR_PREDICTION)
	else:
		_debrief_title_label.text = "MISSION FAILED — RANS WARSPITE DESTROYED"
		_debrief_title_label.add_theme_color_override("font_color", COLOR_ALERT)
	var flank_text: String = "Prevented (Destroyer wing defeated)"
	if info["flank_salvo_launched"]:
		flank_text = "Launched by surviving forward destroyers"
	elif not info["forward_wing_defeated"]:
		flank_text = "Destroyer wing survived"

	var orbit_text: String = (
		"DELIVERED TO CALEDON PRIME ORBIT"
		if info["caledon_orbit_achieved"]
		else ("ABORTED (HYPER ESCAPE)" if is_escaped else "NOT REACHED")
	)
	var intel_block: String = ""
	if _mission_state.intel_captured:
		intel_block = (
			"\n\nCAPTURED INTELLIGENCE — THE VAELOR HEGEMONY:\n"
			+ "• Raiders Unmasked: VHCS Iron Talon & VHCS Black Spire (3rd Raider Squadron)\n"
			+ "• Faction Bonus Unlocked: +10% EW Track Quality vs. Vaelor Hegemony\n"
			+ "• Story Branch Unlocked: Operation Starfall (Trace Vaelor Staging Depot)"
		)
	_debrief_body_label.text = (
		"ENGAGEMENT TIME:  T+%s\n"
		+ "DIPLOMATIC ENVOY:  %s\n"
		+ "ENEMY CRUISERS:  %s (Hull %.0f%%  ·  Commander: %s)\n"
		+ "FORWARD DESTROYER WING:  %s\n"
		+ "FLAGSHIP INTEGRITY:  Hull %.0f%%  ·  Port SW %.0f%%  ·  Starboard SW %.0f%%\n\n"
		+ "SALVO & DEFENSE BREAKDOWN:\n"
		+ "• Hostile Missiles Launched:  %d  (CM: %d  ·  PD: %d  ·  Impacts: %d)\n"
		+ "• Warspite Broadsides Fired:  %d / %d\n"
		+ "• Spitfire CM Salvos Fired:  %d / %d  ·  Gallant Strikes:  %d / %d"
		+ intel_block
	) % [
		_format_duration(info["sim_time_seconds"]),
		orbit_text,
		info["cruiser_group_state"],
		info["cruiser_group_hull_hp"],
		info["enemy_commander_personality"],
		flank_text,
		info["hull_hp"],
		info["port_sidewall_hp"],
		info["starboard_sidewall_hp"],
		info["enemy_total"],
		info["enemy_cm_intercepted"],
		info["enemy_pd_intercepted"],
		info["enemy_impacted"],
		info["warspite_salvos_used"],
		info["warspite_salvos_max"],
		info["counter_salvos_used"],
		info["counter_salvos_max"],
		info["offensive_salvos_used"],
		info["offensive_salvos_max"]
	]
	if is_victory and is_instance_valid(_victory_comm_overlay) and _victory_comm_overlay.has_method("start_victory_call"):
		_debriefing_overlay.visible = false
		_victory_comm_overlay.start_victory_call(
			_mission_state.intel_captured,
			_debrief_body_label.text,
			_audio != null and _audio.is_muted()
		)
	else:
		if is_instance_valid(_victory_comm_overlay) and _victory_comm_overlay.has_method("stop_call"):
			_victory_comm_overlay.stop_call()
		_debriefing_overlay.visible = true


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
	if _mission_state != null:
		return str(_mission_state.get_mission_id())
	var camp: Node = get_node_or_null("/root/CampaignState")
	return str(camp.active_mission_id) if camp != null else "mission_01"


func _restart_mission(replay_current: bool = false) -> void:
	if replay_current:
		var camp: Node = get_node_or_null("/root/CampaignState")
		if camp != null:
			camp.active_mission_id = _get_loaded_campaign_mission_id()
	_mission_state = _create_active_mission_state()
	if _holotank != null:
		_holotank.set_mission_state(_mission_state)
	if _action_window != null:
		_action_window.set_mission_state(_mission_state)
	if _mission_title_label != null:
		_mission_title_label.text = _mission_state.mission_data.title
	if _holotank_heading_label != null:
		_holotank_heading_label.text = "HOLOTANK  /  %s SYSTEM" % _mission_state.star_system_data.system_name.to_upper()
	_debrief_shown = false
	_debriefing_overlay.visible = false
	if is_instance_valid(_victory_comm_overlay) and _victory_comm_overlay.has_method("stop_call"):
		_victory_comm_overlay.stop_call()
	if is_instance_valid(_briefing_overlay):
		if _briefing_overlay.has_method("stop_briefing"):
			_briefing_overlay.stop_briefing()
		_briefing_overlay.queue_free()
	_debrief_header_button.visible = false
	_selected_contact = (
		"convoy_alpha" if _mission_state.is_ghost_trail()
		else ("cruisers" if _mission_state.is_operation_starfall() else "ghost")
	)
	_selected_station = "ASTROGATOR"
	_selected_speed = "1x"
	_time_multiplier = 1.0
	_paused = true
	_pause_button.disabled = false
	_pause_button.text = "RESUME"
	var m_short: String = (
		"MISSION 03" if (_combat_controller != null and _get_loaded_campaign_mission_id() == "mission_03" and replay_current)
		else (
			"MISSION 02A" if _mission_state.is_operation_starfall()
			else ("MISSION 02B" if _mission_state.is_ghost_trail() else "MISSION 01")
		)
	)
	_prototype_tag_label.text = "PROTOTYPE  ·  LAYERED DEFENSE  ·  " + m_short
	_prototype_tag_label.add_theme_color_override("font_color", COLOR_MUTED)
	_reset_immersion_trackers()
	_engine_reported_salvos.clear()
	_engine_active_course_label = ""
	_engine_cic_seen = 0
	# Reload the combat controller BEFORE _sync_all_ui() so the previous mission's
	# concluded outcome cannot immediately re-trigger _show_debriefing().
	if _combat_controller != null:
		load_scenario(_create_active_scenario())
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
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _make_button(text: String, accent: Color) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", 11)
	button.add_theme_color_override("font_color", COLOR_TEXT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_stylebox_override(
		"normal",
		_make_style(Color(0.045, 0.085, 0.13), COLOR_PANEL_EDGE, 6, 7)
	)
	button.add_theme_stylebox_override(
		"hover",
		_make_style(Color(0.075, 0.13, 0.19), accent, 6, 7)
	)
	button.add_theme_stylebox_override(
		"pressed",
		_make_style(Color(0.10, 0.17, 0.23), accent, 6, 7)
	)
	button.add_theme_stylebox_override(
		"focus",
		_make_style(Color.TRANSPARENT, accent, 6, 7)
	)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return button


func _make_style(
	fill: Color,
	border: Color,
	radius: int,
	padding: int
) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(padding)
	return style


func _on_target_clicked(contact_id: String) -> void:
	if _audio != null:
		_audio.play_click()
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
				_detail_note.text = "ROE Protected — scan transponder before engaging." if bool(info["roe_protected"]) else "Weapons free within missile envelope."


func _select_contact(contact_id: String) -> void:
	if _combat_controller != null:
		_selected_contact = contact_id
		var info: Dictionary = _combat_controller.select_contact(contact_id)
		if _holotank != null:
			_holotank.set_selected_contact(contact_id)
		_update_engine_inspector(info)
		_refresh_combat_engine_ui()
		return
	if contact_id == "inbound_salvo" or contact_id.begins_with("inbound_salvo:"):
		_selected_contact = contact_id
		if _holotank != null:
			_holotank.set_selected_contact(contact_id)
		var wave_tag: String = contact_id.substr(14) if contact_id.begins_with("inbound_salvo:") else ""
		var reported_list: Array[Dictionary] = _mission_state.get_reported_inbound_enemy_missiles()
		var inbound_n: int = 0
		for m in reported_list:
			if wave_tag.is_empty() or str(m.get("wave", "")) == wave_tag:
				inbound_n += 1
		_detail_title.text = (
			"INBOUND SALVO [%s] (×%d)" % [wave_tag, inbound_n]
			if not wave_tag.is_empty()
			else "INBOUND HOSTILE SALVO (×%d)" % inbound_n
		)
		_detail_title.add_theme_color_override("font_color", COLOR_ALERT)
		_detail_range.text = "Target: Task Group 14.2"
		_detail_age.text = "Counter-Missile Fire Control Locked" + (" · Wave: " + wave_tag if not wave_tag.is_empty() else "")
		_detail_quality.text = "Use Missile Defense (RANS Spitfire) to intercept."
		_detail_note.text = "Click FIRE COUNTER-MISSILE in Tactical to launch proportional-navigation interceptors at this wave."
		_refresh_tactical_target_options()
		return
	if not _mission_state.get_available_contact_ids().has(contact_id):
		return
	_selected_contact = contact_id
	var report: Dictionary = _mission_state.get_contact_report(contact_id)
	if not report.get("available", false):
		push_error("Selected contact has no available sensor report: " + contact_id)
		return
	_detail_title.text = report["title"]
	_detail_range.text = "Estimated range: %.1f lm" % report["range_light_minutes"]
	_detail_age.text = "Signal age: " + _format_duration(report["delay_seconds"])
	_detail_quality.text = "Track quality: " + report["quality"]
	_detail_note.text = report["note"]
	var is_neutral_contact: bool = (
		contact_id == "ghost"
		or contact_id == "convoy_alpha"
		or contact_id == "convoy_beta"
		or (_mission_state.is_ghost_trail() and contact_id == "cruisers" and not _mission_state.gamma_unmasked)
	)
	_detail_title.add_theme_color_override(
		"font_color",
		(COLOR_GHOST if contact_id == "ghost" or contact_id == "convoy_beta" else COLOR_PREDICTION)
		if is_neutral_contact
		else COLOR_ENEMY
	)

	for id in _contact_buttons:
		var button: Button = _contact_buttons[id]
		var id_neutral: bool = (
			id == "ghost"
			or id == "convoy_alpha"
			or id == "convoy_beta"
			or (_mission_state.is_ghost_trail() and id == "cruisers" and not _mission_state.gamma_unmasked)
		)
		var accent: Color = (
			(COLOR_GHOST if id == "ghost" or id == "convoy_beta" else COLOR_PREDICTION)
			if id_neutral
			else COLOR_ENEMY
		)
		var fill: Color = Color(0.10, 0.16, 0.21) if id == contact_id else Color(0.045, 0.085, 0.13)
		button.add_theme_stylebox_override(
			"normal",
			_make_style(fill, accent if id == contact_id else COLOR_PANEL_EDGE, 6, 9)
		)
	if _holotank != null:
		_holotank.set_selected_contact(contact_id)
	_refresh_tactical_target_options()


func _toggle_alert() -> void:
	_mission_state.toggle_alert_state()
	if _audio != null:
		if _mission_state.is_battle_stations():
			_audio.play_battle_stations()
			_audio.play_voice("xo_battle_stations", true)
			_show_officer_callout("XO", "GENERAL QUARTERS — BATTLE STATIONS, ALL HANDS!", COLOR_ALERT)
		else:
			_audio.play_click()
			_audio.play_voice("xo_cruise")
			_show_officer_callout("XO", "SECURE FROM BATTLE STATIONS — CRUISE CONDITION", COLOR_FRIENDLY)
	_refresh_alert_button()
	if not _mission_state.is_battle_stations() and _selected_station == "TACTICAL":
		_select_station("ASTROGATOR")
	else:
		_refresh_station_buttons()
	if _combat_controller != null:
		_refresh_combat_engine_ui()


func _refresh_alert_button() -> void:
	_alert_state = (
		"BATTLE STATIONS"
		if _mission_state.is_battle_stations()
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


func _refresh_contact_visibility() -> void:
	var available_ids: Array[String] = _mission_state.get_available_contact_ids()
	for contact_id in _contact_buttons:
		var button: Button = _contact_buttons[contact_id]
		var is_vis: bool = available_ids.has(contact_id)
		button.visible = is_vis
		if is_vis:
			var c_def: Dictionary = _mission_state.get_contact_definition(contact_id)
			var live_r: float = _mission_state.get_target_live_range_lm(contact_id)
			var disp_r: float = live_r if live_r < 900.0 else float(c_def.get("range_light_minutes", 0.0))
			button.text = "%s\n%.1f lm  ·  %s" % [
				c_def.get("title", contact_id),
				disp_r,
				c_def.get("quality", "LOW")
			]
	_contact_count_label.text = "%d reported" % available_ids.size()


func _refresh_mission_clock() -> void:
	var elapsed_seconds: int = int(_mission_state.get_sim_time_seconds())
	_mission_clock_label.text = "T+%02d:%02d" % [
		elapsed_seconds / 60,
		elapsed_seconds % 60
	]
	_next_event_label.text = "NEXT  ·  " + _mission_state.get_next_event_text()


func _refresh_tactical_picture() -> void:
	_holotank.set_tactical_picture(_mission_state.get_tactical_picture())


func _refresh_ew_status() -> void:
	if _combat_controller != null:
		return
	var ew: Dictionary = _mission_state.get_ew_summary()
	var is_active: bool = ew["sensor_mode"] == "ACTIVE"
	var is_transmitting: bool = ew["sensor_order_status"] == "TRANSMITTING"

	_sensor_mode_button.disabled = is_transmitting
	if is_transmitting:
		_sensor_mode_button.text = "SWITCHING TO %s  ·  %s" % [
			ew["pending_sensor_mode"],
			_format_duration(ew["sensor_order_remaining_seconds"])
		]
	elif is_active:
		_sensor_mode_button.text = "RETURN TO PASSIVE SENSORS"
	else:
		_sensor_mode_button.text = "ENABLE ACTIVE SENSORS"

	var emission_tag: String = "STEALTH"
	var status_color: Color = COLOR_GHOST
	if ew["enemy_counter_ew_active"]:
		emission_tag = "EXPOSED  ·  ENEMY COUNTER-EW"
		status_color = COLOR_ALERT
	elif ew["task_group_exposed"]:
		emission_tag = "EMISSIONS EXPOSED"
		status_color = COLOR_PREDICTION

	_ew_status_label.text = "EW: %s  ·  %s" % [ew["sensor_mode"], emission_tag]
	_ew_status_label.add_theme_color_override("font_color", status_color)
	_ew_breakdown_label.text = (
		"S %.0f / J %.0f / D %.0f / N %.0f  ·  Q %.0f%%  ·  CM %.0f%%"
		% [
			ew["sensor_strength"],
			ew["enemy_jammer_strength"],
			ew["enemy_decoy_strength"],
			ew["background_noise"],
			ew["track_quality"] * 100.0,
			ew["hit_probability"] * 100.0
		]
	)
	if _ew_decoy_button != null:
		_ew_decoy_button.disabled = not _mission_state.can_deploy_ew_decoy()
		var is_sf_ew: bool = _mission_state.is_operation_starfall()
		if _mission_state.ew_decoy_active_remaining > 0.0:
			_ew_decoy_button.text = (
				"SPECTRE DECOY ACTIVE (%ds) · SPOOFING" % int(ceil(_mission_state.ew_decoy_active_remaining))
				if is_sf_ew
				else "DECOY ACTIVE (%ds) · +25%% PD" % int(ceil(_mission_state.ew_decoy_active_remaining))
			)
			_ew_decoy_status.text = (
				"RANS Spectre Ghost Drone luring VHN Picket Destroyers off-axis (+25% PD & extended stealth)!"
				if is_sf_ew
				else "False flagship wedge blooming — enemy seeker locks split!"
			)
			_ew_decoy_status.add_theme_color_override("font_color", COLOR_GHOST)
		elif _mission_state.ew_decoy_cooldown_seconds > 0.0:
			_ew_decoy_button.text = "DECOY RACK CYCLING (%ds)" % int(ceil(_mission_state.ew_decoy_cooldown_seconds))
			_ew_decoy_status.text = (
				"RANS Spectre: %d/%d Ghost Decoy Drones remaining." % [_mission_state.ew_decoy_charges, _mission_state.ew_decoy_max_charges]
				if is_sf_ew
				else "%d/%d decoy drones remaining." % [_mission_state.ew_decoy_charges, _mission_state.ew_decoy_max_charges]
			)
			_ew_decoy_status.add_theme_color_override("font_color", COLOR_MUTED)
		else:
			_ew_decoy_button.text = (
				"SPECTRE: LAUNCH GHOST DECOY (%d/%d)" % [_mission_state.ew_decoy_charges, _mission_state.ew_decoy_max_charges]
				if is_sf_ew
				else "DEPLOY DECOY DRONE (%d/%d)" % [_mission_state.ew_decoy_charges, _mission_state.ew_decoy_max_charges]
			)
			if is_sf_ew:
				_ew_decoy_status.text = (
					"VHN Pickets spoofed — safe to close on Anvil Station under Passive EMCON!"
					if (_mission_state.picket_spoofed_by_decoy and not _mission_state.tarsis_alarm_triggered)
					else ("RANS Spectre (FF-19): Launch to spoof VHN Picket Destroyers & extend EMCON stealth (+25% PD)." if _mission_state.ew_decoy_charges > 0 else "Spectre decoy drone racks depleted.")
				)
			else:
				_ew_decoy_status.text = "Ready — adds +25% PD evasion for 45s." if _mission_state.ew_decoy_charges > 0 else "Decoy drone racks depleted."
			_ew_decoy_status.add_theme_color_override("font_color", COLOR_GHOST if _mission_state.ew_decoy_charges > 0 else COLOR_MUTED)
	if _ew_scan_button != null:
		var is_gt_ew: bool = _mission_state.is_ghost_trail()
		_ew_scan_button.visible = is_gt_ew
		_ew_scan_status.visible = is_gt_ew
		if is_gt_ew:
			var can_scan: bool = _mission_state.can_scan_transponder(_selected_contact)
			_ew_scan_button.disabled = not can_scan
			var c_def: Dictionary = _mission_state.get_contact_definition(_selected_contact)
			_ew_scan_button.text = "SPECTRE: SCAN %s" % str(c_def.get("title", "CONTACT")).substr(0, 18)
			if _mission_state.gamma_unmasked:
				_ew_scan_status.text = "Convoy Gamma UNMASKED as Vaelor Q-Ship! Cripple drives (<=35% hull, avoid overkill) & board in FLAG COMMS."
				_ew_scan_status.add_theme_color_override("font_color", COLOR_ALERT)
			elif can_scan:
				_ew_scan_status.text = "RANS Spectre directional scanner ready (within 4.0 lm) — click to interrogate transponder."
				_ew_scan_status.add_theme_color_override("font_color", COLOR_PREDICTION)
			else:
				_ew_scan_status.text = "Close within 4.0 lm of an unverified convoy (Alpha, Beta, or Gamma) to scan its transponder."
				_ew_scan_status.add_theme_color_override("font_color", COLOR_MUTED)
	if is_active:
		_sensor_picture_label.text = "ACTIVE RADAR  ·  %s" % emission_tag
		_sensor_picture_label.add_theme_color_override("font_color", status_color)
	elif ew["task_group_exposed"]:
		_sensor_picture_label.text = "PASSIVE SENSORS  ·  %s" % emission_tag
		_sensor_picture_label.add_theme_color_override("font_color", status_color)
	else:
		_sensor_picture_label.text = "PASSIVE SENSOR PICTURE"
		_sensor_picture_label.add_theme_color_override("font_color", COLOR_MUTED)


func _toggle_sensor_mode() -> void:
	if _combat_controller != null:
		var CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
		var flag = _combat_controller.engine.get_unit(_combat_controller.flagship_id)
		if flag != null:
			var next_mode: int = CombatUnitRef.SensorMode.PASSIVE if flag.sensor_mode == CombatUnitRef.SensorMode.ACTIVE else CombatUnitRef.SensorMode.ACTIVE
			_combat_controller.issue_sensor_mode(next_mode)
			_set_status("SENSORS SWITCHED TO %s" % ("ACTIVE" if next_mode == CombatUnitRef.SensorMode.ACTIVE else "PASSIVE"), COLOR_PREDICTION)
			_refresh_combat_engine_ui()
		return
	if not _mission_state.toggle_sensor_mode():
		_set_status("SENSOR MODE ORDER ALREADY IN TRANSMISSION", COLOR_MUTED)
		return
	var ew: Dictionary = _mission_state.get_ew_summary()
	_set_status(
		"SENSOR ORDER QUEUED  ·  SWITCHING TO %s (%s)"
		% [ew["pending_sensor_mode"], _format_duration(ew["sensor_order_remaining_seconds"])],
		COLOR_PREDICTION
	)
	_refresh_ew_status()


func _toggle_auto_pause() -> void:
	_mission_state.toggle_auto_pause_on_salvo_warning()
	_refresh_auto_pause_button()


func _refresh_auto_pause_button() -> void:
	if _auto_pause_button == null:
		return
	var enabled: bool = _mission_state.auto_pause_on_salvo_warning
	_auto_pause_button.text = "AUTO-PAUSE: ON" if enabled else "AUTO-PAUSE: OFF"
	var accent: Color = COLOR_PREDICTION if enabled else COLOR_PANEL_EDGE
	_auto_pause_button.add_theme_stylebox_override(
		"normal",
		_make_style(Color(0.045, 0.085, 0.13), accent, 6, 7)
	)


func _refresh_defense_status() -> void:
	if _combat_controller != null:
		return
	var defense: Dictionary = _mission_state.get_defense_summary()
	_defense_status_label.text = (
		"HULL: %.0f%%\nPORT SIDEWALL: %.0f%%\nSTARBOARD SIDEWALL: %.0f%%"
		% [
			defense["hull_hp"],
			defense["port_sidewall_hp"],
			defense["starboard_sidewall_hp"]
		]
	)
	var hull_color: Color = (
		COLOR_ALERT
		if defense["hull_hp"] < defense["max_hull_hp"]
		else COLOR_FRIENDLY
	)
	_defense_status_label.add_theme_color_override("font_color", hull_color)

	var pd_tag: String = "POINT DEFENSE: %.0f%%" % (defense["pd_probability"] * 100.0)
	if defense["screen_pd_bonus_active"]:
		pd_tag += "  (SPITFIRE SCREEN)"
	_tactical_pd_label.text = pd_tag
	_tactical_pd_label.add_theme_color_override(
		"font_color",
		COLOR_FRIENDLY if defense["screen_pd_bonus_active"] else COLOR_MUTED
	)

	var shield_tag: String = "SHIELDED" if defense["aspect_shielded"] else "UNSHIELDED THROAT"
	_defense_aspect_label.text = "PRESENTED ASPECT: %s (%s)" % [
		defense["presented_aspect"],
		shield_tag
	]
	_defense_aspect_label.add_theme_color_override(
		"font_color",
		COLOR_FRIENDLY if defense["aspect_shielded"] else COLOR_ALERT
	)

	var is_transmitting: bool = defense["aspect_order_status"] == "TRANSMITTING"
	if is_transmitting:
		_astrogator_order_label.text = "ROLLING TO %s SIDEWALL  ·  ETA %s" % [
			defense["pending_aspect"],
			_format_duration(defense["aspect_order_remaining_seconds"])
		]
		_astrogator_order_label.add_theme_color_override("font_color", COLOR_PREDICTION)
	elif not _mission_state.is_battle_stations():
		_astrogator_order_label.text = "Raise Battle Stations to order a combat roll."
		_astrogator_order_label.add_theme_color_override("font_color", COLOR_MUTED)
	else:
		_astrogator_order_label.text = "Helm ready for sidewall roll order (60s execution)."
		_astrogator_order_label.add_theme_color_override("font_color", COLOR_MUTED)

	_port_sidewall_button.disabled = not _mission_state.can_order_present_aspect(
		Mission01BridgeState.PresentedAspect.PORT
	)
	_starboard_sidewall_button.disabled = not _mission_state.can_order_present_aspect(
		Mission01BridgeState.PresentedAspect.STARBOARD
	)

	var intercept_status: String = _mission_state.get_intercept_order_status()
	if (
		intercept_status == "ACTIVE"
		and _mission_state.intercept_course == Mission01BridgeState.InterceptCourse.HYPER_OUT
	):
		var eta_txt: String = _format_duration(_mission_state.get_hyper_limit_eta_seconds())
		if _mission_state.is_hyper_out_fast_forward_allowed():
			_intercept_status_label.text = (
				"HYPER OUT: CLEAR ESCAPE  ·  60x WARP\nHyper-Limit ETA: %s  ·  Enemy cannot intercept"
				% eta_txt
			)
			_intercept_status_label.add_theme_color_override("font_color", COLOR_PREDICTION)
		else:
			_intercept_status_label.text = (
				"HYPER OUT: CONTESTED  ·  NORMAL TIME\nHyper-Limit ETA: %s  ·  Enemy can intercept!"
				% eta_txt
			)
			_intercept_status_label.add_theme_color_override("font_color", COLOR_ALERT)
	elif intercept_status == "TRANSMITTING":
		_intercept_status_label.text = "PLOTTING COURSE  ·  ETA %s" % _format_duration(
			_mission_state.get_intercept_order_remaining_seconds()
		)
		_intercept_status_label.add_theme_color_override("font_color", COLOR_PREDICTION)
	elif intercept_status == "ACTIVE":
		var pic: Dictionary = _mission_state.get_tactical_picture()
		_intercept_status_label.text = (
			"EXECUTING: %s\nSpeed: %.4fc  ·  Burn: %.1f km/s²\nCruiser range: %.2f lm  ·  Closing: %.4fc"
			% [
				_mission_state.get_intercept_course_name(),
				pic.get("flagship_speed_c", 0.0),
				pic.get("flagship_accel_mps2", 0.0) / 1000.0,
				pic.get("cruiser_live_range_lm", 8.0),
				pic.get("cruiser_closing_c", 0.0)
			]
		)
		_intercept_status_label.add_theme_color_override("font_color", COLOR_GHOST)
	elif not _mission_state.can_plot_cruiser_intercept():
		_intercept_status_label.text = "No hostile capital tracks confirmed. Hyper Out escape is always available."
		_intercept_status_label.add_theme_color_override("font_color", COLOR_MUTED)
	else:
		_intercept_status_label.text = "3 intercept plots displayed on Holotank. Select a course below or click its marker."
		_intercept_status_label.add_theme_color_override("font_color", COLOR_FRIENDLY)

	for course_key in _intercept_buttons:
		var ibtn: Button = _intercept_buttons[course_key]
		ibtn.disabled = not _mission_state.can_order_intercept_course(course_key)
	_caledon_orbit_button.disabled = not _mission_state.can_order_caledon_orbit()
	_hyper_out_button.disabled = not _mission_state.can_order_intercept_course(
		Mission01BridgeState.InterceptCourse.HYPER_OUT
	)

	if defense["mission_outcome"] == "VICTORY":
		_engineering_outcome_label.text = "STATUS: SALVO SURVIVED (%s)" % defense["last_defense_outcome"]
		_engineering_outcome_label.add_theme_color_override("font_color", COLOR_FRIENDLY)
		_prototype_tag_label.text = "MISSION 01 SALVO SURVIVED  ·  " + defense["last_defense_outcome"]
		_prototype_tag_label.add_theme_color_override("font_color", COLOR_FRIENDLY)
	elif defense["mission_outcome"] == "ESCAPED":
		_engineering_outcome_label.text = "STATUS: ESCAPED VIA HYPER-TRANSLATION"
		_engineering_outcome_label.add_theme_color_override("font_color", COLOR_PREDICTION)
		_prototype_tag_label.text = "MISSION ABORTED  ·  TASK GROUP ESCAPED"
		_prototype_tag_label.add_theme_color_override("font_color", COLOR_PREDICTION)
	elif defense["mission_outcome"] == "DEFEAT":
		_engineering_outcome_label.text = "STATUS: FLAGSHIP LOST (MISSION FAILED)"
		_engineering_outcome_label.add_theme_color_override("font_color", COLOR_ALERT)
		_prototype_tag_label.text = "MISSION FAILED  ·  FLAGSHIP DESTROYED"
		_prototype_tag_label.add_theme_color_override("font_color", COLOR_ALERT)
	else:
		_engineering_outcome_label.text = "STATUS: ALL SYSTEMS NOMINAL"
		_engineering_outcome_label.add_theme_color_override("font_color", COLOR_MUTED)

	_refresh_engineering_panel()


func _refresh_engineering_panel() -> void:
	if _eng_heat_bar == null:
		return
	var eng: Dictionary = _mission_state.get_engineering_summary()
	var heat: float = eng["reactor_heat"]
	var heat_col: Color = COLOR_ALERT if heat >= 75.0 else (COLOR_PREDICTION if heat >= 45.0 else COLOR_FRIENDLY)
	_eng_heat_label.text = "%d%%" % int(round(heat))
	_eng_heat_label.add_theme_color_override("font_color", heat_col)
	_eng_heat_bar.value = heat
	var hsb: StyleBoxFlat = StyleBoxFlat.new()
	hsb.bg_color = heat_col
	hsb.corner_radius_top_left = 3
	hsb.corner_radius_top_right = 3
	hsb.corner_radius_bottom_left = 3
	hsb.corner_radius_bottom_right = 3
	_eng_heat_bar.add_theme_stylebox_override("fill", hsb)

	_eng_sw_boost_btn.disabled = not eng["can_sidewall_boost"]
	if eng["sidewall_boost_active"]:
		_eng_sw_boost_btn.text = "RECHARGING SIDEWALL  (%ds)" % int(ceil(eng["sidewall_boost_remaining"]))
		_eng_sw_boost_status.text = "Emergency capacitors routing +1.25 HP/s to presented sidewall."
		_eng_sw_boost_status.add_theme_color_override("font_color", COLOR_GHOST)
	elif eng["sidewall_boost_cooldown"] > 0.0:
		_eng_sw_boost_btn.text = "CAPACITOR COOLDOWN  (%s)" % _format_duration(eng["sidewall_boost_cooldown"])
		_eng_sw_boost_status.text = "Capacitor banks cycling before next boost."
		_eng_sw_boost_status.add_theme_color_override("font_color", COLOR_MUTED)
	else:
		_eng_sw_boost_btn.text = "SIDEWALL CAPACITOR BOOST (+37 HP)"
		_eng_sw_boost_status.text = "Ready when sidewall damaged & heat <= 72%." if _mission_state.is_battle_stations() else "Requires Battle Stations."
		_eng_sw_boost_status.add_theme_color_override("font_color", COLOR_GHOST if eng["can_sidewall_boost"] else COLOR_MUTED)

	_eng_dc_btn.disabled = not eng["can_damage_control"]
	if eng["damage_control_active"]:
		_eng_dc_btn.text = "DAMAGE CONTROL: ACTIVE (CLICK TO RECALL)"
		_eng_dc_status.text = "Repair parties patching hull toward 85% integrity."
		_eng_dc_status.add_theme_color_override("font_color", COLOR_FRIENDLY)
	else:
		_eng_dc_btn.text = "DISPATCH DAMAGE CONTROL TEAMS"
		_eng_dc_status.text = "Available when hull drops below 85%." if not eng["can_damage_control"] else "Hull breach detected — teams ready to deploy."
		_eng_dc_status.add_theme_color_override("font_color", COLOR_PREDICTION if eng["can_damage_control"] else COLOR_MUTED)

	_eng_overdrive_btn.disabled = not eng["can_toggle_overdrive"]
	if eng["overdrive_active"]:
		_eng_overdrive_btn.text = "REACTOR OVERDRIVE: ENGAGED (+25% / +30%)"
		_eng_overdrive_status.text = "+25% thrust & +30% lasers · Heat rising!"
		_eng_overdrive_status.add_theme_color_override("font_color", COLOR_PREDICTION)
	elif eng["overdrive_overheated"]:
		_eng_overdrive_btn.text = "OVERDRIVE LOCKED (THERMAL COOLDOWN)"
		_eng_overdrive_status.text = "Cooling below 60% thermal threshold..."
		_eng_overdrive_status.add_theme_color_override("font_color", COLOR_ALERT)
	else:
		_eng_overdrive_btn.text = "ENGAGE REACTOR OVERDRIVE (+25% / +30%)"
		_eng_overdrive_status.text = "Boosts intercept burn & close-range lasers." if _mission_state.is_battle_stations() else "Requires Battle Stations."
		_eng_overdrive_status.add_theme_color_override("font_color", COLOR_MUTED)

	# Refresh 4-Subsystem status + DC priority buttons (#2)
	var sub: Dictionary = _mission_state.get_subsystem_summary()
	var sub_vals: Dictionary = {
		"hull": _mission_state.warspite_hull_hp,
		"port_sw": sub["port_sw"],
		"stbd_sw": sub["stbd_sw"],
		"reactor": sub["reactor"],
		"fire_control": sub["fire_control"]
	}
	var sub_names: Dictionary = {
		"hull": "HULL PLATING",
		"port_sw": "PORT SW EMITTER",
		"stbd_sw": "STBD SW EMITTER",
		"reactor": "MAIN REACTOR",
		"fire_control": "FIRE-CONTROL"
	}
	for skey in _subsys_labels:
		var hp_v: float = float(sub_vals.get(skey, 100.0))
		var sl: Label = _subsys_labels[skey]
		sl.text = "%s: %.0f%%" % [sub_names[skey], hp_v]
		sl.add_theme_color_override("font_color", COLOR_ALERT if hp_v < 65.0 else (COLOR_PREDICTION if hp_v < 95.0 else COLOR_FRIENDLY))
		var pb: Button = _dc_prio_buttons[skey]
		var is_p: bool = (sub["dc_priority"] == skey)
		pb.text = "★ DC" if is_p else "DC"
		pb.add_theme_stylebox_override("normal", _make_style(Color(0.08, 0.22, 0.18) if is_p else Color(0.045, 0.08, 0.12), COLOR_FRIENDLY if is_p else COLOR_PANEL_EDGE, 4, 4))

	# Refresh Crew Stress bar & Composure button (#3)
	if _stress_bar != null:
		var st: float = _mission_state.crew_stress
		var st_col: Color = COLOR_ALERT if st >= 65.0 else (COLOR_PREDICTION if st >= 30.0 else COLOR_FRIENDLY)
		var st_tag: String = "HIGH STRESS" if st >= 65.0 else ("TENSE" if st >= 30.0 else "CALM")
		_stress_label.text = "%.0f%% (%s · %.1fs ORD)" % [st, st_tag, _mission_state.get_effective_order_resolution_seconds()]
		_stress_label.add_theme_color_override("font_color", st_col)
		_stress_bar.value = st
		var ssb: StyleBoxFlat = StyleBoxFlat.new()
		ssb.bg_color = st_col
		ssb.set_corner_radius_all(3)
		_stress_bar.add_theme_stylebox_override("fill", ssb)
		_composure_button.disabled = not _mission_state.can_order_crew_composure()
		if _mission_state.composure_cooldown_seconds > 0.0:
			_composure_button.text = "XO RALLY COOLDOWN (%ds)" % int(ceil(_mission_state.composure_cooldown_seconds))
		else:
			_composure_button.text = "XO RALLY: STEADY BRIDGE (-32% STRESS)"

	# Refresh ToT Salvo button (#1)
	if _tot_salvo_button != null:
		_tot_salvo_button.disabled = not _mission_state.can_fire_tot_salvo()
		if _mission_state.can_fire_tot_salvo():
			_tot_salvo_status.text = "Synchronized 8-missile Time-on-Target strike ready (+18% PD saturation)!"
			_tot_salvo_status.add_theme_color_override("font_color", COLOR_PREDICTION)
		else:
			_tot_salvo_status.text = "Requires Warspite broadside ready + 1 extra magazine charge."
			_tot_salvo_status.add_theme_color_override("font_color", COLOR_MUTED)


func _order_sidewall_boost() -> void:
	if _combat_controller != null:
		var res: Dictionary = _combat_controller.issue_sidewall_boost()
		if res.get("ok", false):
			if _audio != null:
				_audio.play_click()
			_show_officer_callout("ENGINEERING", "SIDEWALL CAPACITOR BOOST — +38 HP ROUTED TO SHIELDS!", COLOR_GHOST)
		else:
			_set_status(str(res.get("reason", "BOOST UNAVAILABLE")), COLOR_MUTED)
		_refresh_combat_engine_ui()
		return
	if not _mission_state.order_sidewall_boost():
		return
	if _audio != null:
		_audio.play_click()
		_audio.play_voice("eng_sw_boost")
	_show_officer_callout("ENGINEERING", "SIDEWALL CAPACITOR BOOST ENGAGED (+37 HP / 30s)", COLOR_GHOST)
	_refresh_defense_status()


func _toggle_damage_control() -> void:
	if _combat_controller != null:
		var res: Dictionary = _combat_controller.toggle_damage_control()
		if res.get("ok", false):
			if _audio != null:
				_audio.play_click()
			_show_officer_callout("ENGINEERING", "DAMAGE CONTROL TEAMS DISPATCHED!" if bool(res.get("active", false)) else "DAMAGE CONTROL STOOD DOWN.", COLOR_FRIENDLY)
		_refresh_combat_engine_ui()
		return
	if not _mission_state.toggle_damage_control():
		return
	if _audio != null:
		_audio.play_click()
	var msg: String = "DAMAGE CONTROL PARTIES DEPLOYED TO HULL BREACHES" if _mission_state.damage_control_active else "DAMAGE CONTROL PARTIES STANDING DOWN"
	_show_officer_callout("ENGINEERING", msg, COLOR_FRIENDLY)
	_refresh_defense_status()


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
	if _combat_controller != null:
		var res: Dictionary = _combat_controller.toggle_reactor_overdrive()
		if res.get("ok", false):
			if _audio != null:
				_audio.play_click()
			_show_officer_callout("ENGINEERING", "REACTOR OVERDRIVE ENGAGED!" if bool(res.get("active", false)) else "REACTOR OVERDRIVE DISENGAGED.", COLOR_PREDICTION)
		_refresh_combat_engine_ui()
		return
	if not _mission_state.toggle_reactor_overdrive():
		return
	if _audio != null:
		_audio.play_click()
		if _mission_state.reactor_overdrive_active:
			_audio.play_voice("eng_overdrive")
	var msg: String = "REACTOR OVERDRIVE ONLINE — +25% THRUST & +30% LASERS" if _mission_state.reactor_overdrive_active else "REACTOR RETURNED TO STANDARD OUTPUT"
	_show_officer_callout("ENGINEERING", msg, COLOR_PREDICTION if _mission_state.reactor_overdrive_active else COLOR_MUTED)
	_refresh_defense_status()


func _order_intercept_course(target_course: int) -> void:
	if _combat_controller != null:
		var CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
		var flag_id: String = _combat_controller.flagship_id
		var flag_pos: Vector2 = _combat_controller.engine.get_unit_position_lm(flag_id)
		var tgt_pos: Vector2 = flag_pos + Vector2(3.0, 0.0)
		var tgt_name: String = "COURSE"
		var is_body_tgt: bool = false
		if target_course == Mission01BridgeState.InterceptCourse.ORBIT_CALEDON:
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
			Mission01BridgeState.InterceptCourse.BROADSIDE_CLOSURE:
				if has_tgt:
					_combat_controller.issue_intercept(_selected_contact, "BROADSIDE_CLOSURE")
				else:
					_combat_controller.issue_waypoint(tgt_pos - dir_v * 1.3 + perp_v * 1.55)
				_combat_controller.issue_aspect(CombatUnitRef.Aspect.PORT)
				label_txt = "OBLIQUE BROADSIDE INTERCEPT"
			Mission01BridgeState.InterceptCourse.FLANK_INTERCEPT:
				if has_tgt:
					_combat_controller.issue_intercept(_selected_contact, "FLANK_INTERCEPT")
				else:
					_combat_controller.issue_waypoint(tgt_pos)
				_combat_controller.issue_aspect(CombatUnitRef.Aspect.FORE)
				label_txt = "HIGH-G DIRECT INTERCEPT"
			Mission01BridgeState.InterceptCourse.HOLD_COURSE:
				if has_tgt:
					_combat_controller.issue_intercept(_selected_contact, "HOLD_COURSE")
				else:
					_combat_controller.issue_waypoint(flag_pos - dir_v * 1.6 + perp_v * 2.1)
				_combat_controller.issue_aspect(CombatUnitRef.Aspect.PORT)
				label_txt = "DEFENSIVE STAND-OFF"
			Mission01BridgeState.InterceptCourse.HYPER_OUT:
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
		return
	if not _mission_state.order_intercept_course(target_course):
		if not _mission_state.is_battle_stations():
			_set_status("RAISE BATTLE STATIONS BEFORE PLOTTING COMBAT INTERCEPT", COLOR_ALERT)
		elif not _mission_state.can_plot_cruiser_intercept():
			_set_status("NO CONFIRMED CRUISER TRACKS FOR INTERCEPT", COLOR_MUTED)
		else:
			_set_status("INTERCEPT COURSE ALREADY ACTIVE OR TRANSMITTING", COLOR_MUTED)
		return
	_set_status(
		"ASTROGATOR PLOTTING INTERCEPT  ·  %s (60s)"
		% _mission_state.get_intercept_course_name(target_course),
		COLOR_PREDICTION
	)
	_refresh_defense_status()


func _order_present_aspect(target_aspect: int) -> void:
	if _combat_controller != null:
		if not _mission_state.is_battle_stations():
			_set_status("RAISE BATTLE STATIONS BEFORE ORDERING SIDEWALL ROLL", COLOR_ALERT)
			return
		_combat_controller.issue_aspect(target_aspect)
		_set_status("HELM ROLLING TO PRESENT SELECTED SIDEWALL ASPECT", COLOR_FRIENDLY)
		_refresh_combat_engine_ui()
		return
	if not _mission_state.order_present_aspect(target_aspect):
		if not _mission_state.is_battle_stations():
			_set_status("RAISE BATTLE STATIONS BEFORE ORDERING SIDEWALL ROLL", COLOR_ALERT)
		else:
			_set_status("SIDEWALL MANEUVER ALREADY IN TRANSMISSION OR ACTIVE", COLOR_MUTED)
		return
	_refresh_defense_status()


func _refresh_order_status() -> void:
	if _combat_controller != null:
		return
	if _bearing_status_label != null:
		_bearing_status_label.text = _mission_state.get_heading_bearing_status_text()
		var broadside_ok: bool = _mission_state.is_broadside_bearing_on_cruisers()
		_bearing_status_label.add_theme_color_override(
			"font_color",
			COLOR_PREDICTION if _mission_state.flagship_rolling else (COLOR_FRIENDLY if broadside_ok else COLOR_ALERT)
		)
	if _turnover_button != null:
		var spd_c: float = _mission_state.get_flagship_speed_c()
		var is_stopped: bool = spd_c < 0.0002
		var is_braking: bool = (
			_mission_state.intercept_course == Mission01BridgeState.InterceptCourse.TURNOVER_BRAKE
			and not is_stopped
		)
		_turnover_button.disabled = is_stopped
		if is_stopped:
			_turnover_button.text = "ALL STOP (0.000c)"
		elif is_braking:
			_turnover_button.text = "BRAKING · %.3fc → 0" % spd_c
		else:
			_turnover_button.text = "FLIP & BRAKE"
		_turnover_button.add_theme_stylebox_override(
			"normal",
			_make_style(
				Color(0.14, 0.11, 0.04) if is_braking else Color(0.045, 0.085, 0.13),
				COLOR_PREDICTION if is_braking else (COLOR_PANEL_EDGE if is_stopped else COLOR_PREDICTION),
				6,
				6
			)
		)
	for th_val in _throttle_buttons:
		var tb: Button = _throttle_buttons[th_val]
		var selected: bool = absf(_mission_state.flagship_throttle - float(th_val)) < 0.05
		tb.add_theme_stylebox_override(
			"normal",
			_make_style(
				Color(0.10, 0.16, 0.21) if selected else Color(0.045, 0.085, 0.13),
				COLOR_PREDICTION if selected else COLOR_PANEL_EDGE,
				6,
				6
			)
		)
	match _mission_state.get_screen_order_status():
		"TRANSMITTING":
			_screen_order_button.disabled = true
			_flag_comms_status_label.text = (
				"ESCORT ORDER TRANSMITTING  ·  %s"
				% _format_duration(_mission_state.get_screen_order_remaining_seconds())
			)
			_flag_comms_status_label.add_theme_color_override("font_color", COLOR_PREDICTION)
		"ACTIVE":
			_screen_order_button.disabled = true
			if _mission_state.is_escort_screen_formation_established():
				_flag_comms_status_label.text = "SCREEN FORMATION ESTABLISHED  ·  SPITFIRE PD BONUS ACTIVE"
				_flag_comms_status_label.add_theme_color_override("font_color", COLOR_FRIENDLY)
			else:
				_flag_comms_status_label.text = "ESCORTS MANEUVERING TO SCREEN  ·  PD BONUS PENDING"
				_flag_comms_status_label.add_theme_color_override("font_color", COLOR_PREDICTION)
		"NOT_ISSUED":
			_screen_order_button.disabled = not _mission_state.is_battle_stations()
			if _mission_state.is_battle_stations():
				_flag_comms_status_label.text = "ESCORTS STANDING BY  ·  READY FOR SCREEN ORDER"
			else:
				_flag_comms_status_label.text = "ESCORTS IN CRUISE FORMATION  ·  RAISE BATTLE STATIONS"
			_flag_comms_status_label.add_theme_color_override("font_color", COLOR_MUTED)

	var hail: Dictionary = _mission_state.get_hail_summary()
	var selected_def: Dictionary = _mission_state.get_contact_definition(_selected_contact)
	var rtt_str: String = _format_duration(_mission_state.get_hail_round_trip_seconds(_selected_contact))
	_hail_contact_button.text = "HAIL %s  (RTT %s)" % [selected_def["title"], rtt_str]
	_hail_contact_button.disabled = not _mission_state.can_hail_contact(_selected_contact)
	match hail["state"]:
		"IN_TRANSIT":
			_hail_status_label.text = "HAIL IN TRANSIT  ·  REPLY ETA %s" % _format_duration(hail["remaining_seconds"])
			_hail_status_label.add_theme_color_override("font_color", COLOR_PREDICTION)
			_hail_response_label.text = ""
		"RESPONSE_RECEIVED":
			_hail_status_label.text = "INCOMING TRANSMISSION RECEIVED"
			_hail_status_label.add_theme_color_override("font_color", COLOR_ALERT)
			_hail_response_label.text = hail["response_text"]
			_hail_response_label.add_theme_color_override("font_color", COLOR_TEXT)
		"NO_RESPONSE":
			_hail_status_label.text = "NO RESPONSE ON HAIL CHANNELS"
			_hail_status_label.add_theme_color_override("font_color", COLOR_MUTED)
			_hail_response_label.text = hail["response_text"]
			_hail_response_label.add_theme_color_override("font_color", COLOR_MUTED)
		_:
			_hail_status_label.text = "Select a contact on the left or holotank to hail."
			_hail_status_label.add_theme_color_override("font_color", COLOR_MUTED)
			_hail_response_label.text = ""

	if _marine_boarding_button != null:
		if _combat_controller != null:
			var bs: Dictionary = _combat_controller.get_boarding_status()
			var b_st: String = str(bs.get("state", "UNAVAILABLE"))
			_marine_boarding_button.disabled = not _combat_controller.can_dispatch_marines()
			if b_st == "COMPLETED":
				_marine_boarding_button.text = "INTEL CAPTURED  ·  THE VAELOR HEGEMONY"
				_marine_boarding_label.add_theme_color_override("font_color", COLOR_FRIENDLY)
			elif b_st == "IN_PROGRESS":
				_marine_boarding_button.text = "BOARDING IN PROGRESS  (%.0f%%)" % (float(bs.get("progress", 0.0)) * 100.0)
				_marine_boarding_label.add_theme_color_override("font_color", COLOR_PREDICTION)
			else:
				_marine_boarding_button.text = "DISPATCH MARINE BOARDING SHUTTLE"
				_marine_boarding_label.add_theme_color_override("font_color", COLOR_PREDICTION if _combat_controller.can_dispatch_marines() else COLOR_MUTED)
			_marine_boarding_label.text = str(bs.get("text", ""))
		else:
			var b_state: String = _mission_state.get_boarding_status_name()
			_marine_boarding_button.disabled = not _mission_state.can_dispatch_marines()
			if b_state == "COMPLETED":
				_marine_boarding_button.text = "INTEL CAPTURED  ·  THE VAELOR HEGEMONY"
				_marine_boarding_label.add_theme_color_override("font_color", COLOR_FRIENDLY)
			elif b_state in ["SHUTTLE_LAUNCHED", "DOCKING", "SECURING_SHIP"]:
				_marine_boarding_button.text = "BOARDING IN PROGRESS  (%.0f%%)" % (_mission_state.get_boarding_progress() * 100.0)
				_marine_boarding_label.add_theme_color_override("font_color", COLOR_PREDICTION)
			else:
				_marine_boarding_button.text = "DISPATCH MARINE BOARDING SHUTTLE"
				_marine_boarding_label.add_theme_color_override(
					"font_color",
					COLOR_PREDICTION if _mission_state.can_dispatch_marines() else COLOR_MUTED
				)
			_marine_boarding_label.text = _mission_state.get_boarding_status_text()


func _refresh_offensive_salvo_status() -> void:
	_refresh_tactical_target_options()


func _refresh_tactical_target_options() -> void:
	if _combat_controller != null:
		return
	if _tactical_options_box == null or _tactical_target_label == null:
		return
	var opts: Array[Dictionary] = _mission_state.get_tactical_options_for_target(_selected_contact)
	var contact_def: Dictionary = _mission_state.get_contact_definition(_selected_contact)
	var contact_title: String = contact_def.get("title", "NONE")
	if opts.is_empty():
		var live_r: float = _mission_state.get_target_live_range_lm(_selected_contact)
		if _selected_contact == "inbound_salvo" or _selected_contact.begins_with("inbound_salvo:"):
			var w_tag_t: String = _selected_contact.substr(14) if _selected_contact.begins_with("inbound_salvo:") else ""
			var in_n: int = 0
			for m in _mission_state.get_reported_inbound_enemy_missiles():
				if w_tag_t.is_empty() or str(m.get("wave", "")) == w_tag_t:
					in_n += 1
			_tactical_target_label.text = (
				("DESIGNATED TARGET: INBOUND SALVO [%s] (×%d) — Use Missile Defense below." % [w_tag_t, in_n] if not w_tag_t.is_empty() else "DESIGNATED TARGET: INBOUND SALVO (×%d) — Use Missile Defense below." % in_n)
				if in_n > 0
				else "INBOUND SALVO NEUTRALIZED — Select a hostile ship contact."
			)
			_tactical_target_label.add_theme_color_override("font_color", COLOR_ALERT if in_n > 0 else COLOR_MUTED)
		elif _mission_state.is_ghost_trail() and (
			_selected_contact == "convoy_alpha"
			or _selected_contact == "convoy_beta"
			or (_selected_contact == "cruisers" and not _mission_state.gamma_unmasked)
		):
			_tactical_target_label.text = "ROE HOLD: %s — Scan transponder in EW or Hail in FLAG COMMS before engaging." % contact_title
			_tactical_target_label.add_theme_color_override("font_color", COLOR_PREDICTION)
		elif _selected_contact == "ghost" or live_r == INF:
			_tactical_target_label.text = "TARGET: %s — Mark a hostile contact (Destroyers or Cruisers) to evaluate weapon solutions." % contact_title
			_tactical_target_label.add_theme_color_override("font_color", COLOR_MUTED)
		else:
			_tactical_target_label.text = "TARGET: %s — No active hostile threat (neutralized or unreported)." % contact_title
			_tactical_target_label.add_theme_color_override("font_color", COLOR_MUTED)
	else:
		var live_r2: float = _mission_state.get_target_live_range_lm(_selected_contact)
		_tactical_target_label.text = "DESIGNATED TARGET: %s  ·  %.2f lm" % [contact_title, live_r2]
		_tactical_target_label.add_theme_color_override("font_color", COLOR_ENEMY)

	var desired_ids: Array[String] = []
	for opt in opts:
		desired_ids.append(opt["weapon_id"])
	var current_ids: Array = _tactical_option_widgets.keys()
	var needs_rebuild: bool = desired_ids.size() != current_ids.size()
	if not needs_rebuild:
		for wid in desired_ids:
			if not _tactical_option_widgets.has(wid):
				needs_rebuild = true
				break
	if needs_rebuild:
		for child in _tactical_options_box.get_children():
			child.queue_free()
		_tactical_option_widgets.clear()
		for opt in opts:
			var wid: String = opt["weapon_id"]
			var card_panel: PanelContainer = PanelContainer.new()
			card_panel.add_theme_stylebox_override(
				"panel",
				_make_style(Color(0.024, 0.048, 0.078, 0.92), COLOR_PANEL_EDGE, 6, 7)
			)
			var card: VBoxContainer = VBoxContainer.new()
			card.add_theme_constant_override("separation", 4)
			card_panel.add_child(card)

			var hdr: HBoxContainer = HBoxContainer.new()
			var title_lbl: Label = _make_label(opt["title"], 10, COLOR_TEXT)
			title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hdr.add_child(title_lbl)
			var pct_lbl: Label = _make_label("0%", 10, COLOR_PREDICTION)
			hdr.add_child(pct_lbl)
			card.add_child(hdr)

			var bar: ProgressBar = ProgressBar.new()
			bar.min_value = 0.0
			bar.max_value = 100.0
			bar.show_percentage = false
			bar.custom_minimum_size = Vector2(0.0, 5.0)
			card.add_child(bar)

			var btn: Button = _make_button(opt["button_text"], COLOR_FRIENDLY)
			btn.custom_minimum_size.y = 30.0
			btn.pressed.connect(_execute_tactical_weapon.bind(wid))
			card.add_child(btn)

			_tactical_options_box.add_child(card_panel)
			_tactical_option_widgets[wid] = {
				"panel": card_panel,
				"pct": pct_lbl,
				"bar": bar,
				"button": btn
			}

	for opt in opts:
		var wid: String = opt["weapon_id"]
		if not _tactical_option_widgets.has(wid):
			continue
		var w: Dictionary = _tactical_option_widgets[wid]
		var accent_col: Color = _accent_color_from_name(opt["accent"])
		var card_panel: PanelContainer = w["panel"]
		var card_bg: Color = Color(0.03, 0.055, 0.09, 0.92).lerp(Color(0.042, 0.028, 0.030, 0.94), _red_alert_blend)
		card_panel.add_theme_stylebox_override(
			"panel",
			_make_style(card_bg, accent_col if opt["ready"] else COLOR_PANEL_EDGE.lerp(COLOR_PANEL_EDGE_RED, _red_alert_blend), 6, 7)
		)
		card_panel.tooltip_text = opt["status_text"]
		var pct_lbl: Label = w["pct"]
		pct_lbl.text = "READY" if opt["ready"] else ("%d%%" % int(round(opt["readiness_pct"])))
		pct_lbl.add_theme_color_override("font_color", accent_col if opt["ready"] else COLOR_MUTED)
		var bar: ProgressBar = w["bar"]
		bar.value = opt["readiness_pct"]
		var fill_sb: StyleBoxFlat = StyleBoxFlat.new()
		fill_sb.bg_color = accent_col
		fill_sb.corner_radius_top_left = 3
		fill_sb.corner_radius_top_right = 3
		fill_sb.corner_radius_bottom_left = 3
		fill_sb.corner_radius_bottom_right = 3
		bar.add_theme_stylebox_override("fill", fill_sb)
		var btn: Button = w["button"]
		btn.text = opt["button_text"]
		btn.tooltip_text = opt["status_text"]
		btn.disabled = not opt["ready"]
		btn.add_theme_stylebox_override(
			"normal",
			_make_style(
				Color(0.08, 0.14, 0.20).lerp(Color(0.11, 0.055, 0.058), _red_alert_blend) if opt["ready"]
				else Color(0.04, 0.07, 0.10).lerp(Color(0.038, 0.026, 0.028), _red_alert_blend),
				accent_col if opt["ready"] else COLOR_PANEL_EDGE.lerp(COLOR_PANEL_EDGE_RED, _red_alert_blend),
				6,
				6
			)
		)


func _accent_color_from_name(name: String) -> Color:
	match name:
		"GHOST":
			return COLOR_GHOST
		"FRIENDLY":
			return COLOR_FRIENDLY
		"PREDICTION":
			return COLOR_PREDICTION
		"ALERT":
			return COLOR_ALERT
	return COLOR_MUTED


func _execute_tactical_weapon(weapon_id: String) -> void:
	if _combat_controller != null:
		if weapon_id != "engine_scan" and not _mission_state.is_battle_stations():
			_set_status("SOUND BATTLE STATIONS BEFORE FIRING WEAPONS", COLOR_ALERT)
			return
		match weapon_id:
			"engine_broadside":
				_fire_warspite_broadside()
			"engine_escort_strike":
				_fire_offensive_salvo()
			"engine_tot":
				_fire_tot_salvo()
			"engine_scan":
				_scan_selected_transponder()
		_refresh_combat_engine_ui()
		return
	if not _mission_state.execute_tactical_weapon(weapon_id, _selected_contact):
		_set_status("WEAPON SOLUTION NOT READY FOR SELECTED TARGET", COLOR_ALERT)
		return
	if _audio != null:
		_audio.play_click()
	_set_status("TACTICAL FIRE ORDER TRANSMITTED  ·  " + weapon_id, COLOR_GHOST)
	_refresh_offensive_salvo_status()
	_refresh_station_buttons()


func _fire_warspite_broadside() -> void:
	if _combat_controller != null:
		var res: Dictionary = _combat_controller.issue_strike(_selected_contact, "", false)
		_set_status("WARSPITE BROADSIDE LAUNCHED" if res.get("ok", false) else str(res.get("reason", "STRIKE UNAVAILABLE")), COLOR_FRIENDLY if res.get("ok", false) else COLOR_ALERT)
		return
	if not _mission_state.fire_warspite_broadside():
		_set_status(_mission_state.get_warspite_broadside_status_text(), COLOR_ALERT)
		return
	_refresh_offensive_salvo_status()


func _fire_offensive_salvo() -> void:
	if _combat_controller != null:
		var res: Dictionary = _combat_controller.issue_strike(_selected_contact, "escort", false)
		if res.get("ok", false):
			if _audio != null:
				_audio.play_voice("gallant_strike_ack")
			_show_officer_callout("ESCORT STRIKE", "LOCK CONFIRMED — BIRDS AWAY ON YOUR MARK!", COLOR_GHOST)
		else:
			_set_status(str(res.get("reason", "ESCORT STRIKE UNAVAILABLE")), COLOR_ALERT)
		return
	if not _mission_state.fire_offensive_salvo():
		_set_status(_mission_state.get_offensive_salvo_status_text(), COLOR_ALERT)
		return
	if _audio != null:
		_audio.play_voice("gallant_strike_ack")
	_show_officer_callout("RANS GALLANT", "GALLANT ACTUAL — LOCK CONFIRMED, BIRDS AWAY ON YOUR MARK!", COLOR_GHOST)
	_refresh_offensive_salvo_status()


func _fire_tot_salvo() -> void:
	if _combat_controller != null:
		var res: Dictionary = _combat_controller.issue_strike(_selected_contact, "", true)
		_set_status("TIME-ON-TARGET SALVO LAUNCHED" if res.get("ok", false) else str(res.get("reason", "TOT UNAVAILABLE")), COLOR_PREDICTION if res.get("ok", false) else COLOR_ALERT)
		return
	if not _mission_state.fire_tot_salvo():
		_set_status("TIME-ON-TARGET SALVO NOT READY", COLOR_ALERT)
		return
	if _audio != null:
		_audio.play_click()
		_audio.play_voice("tac_tot_staged", true)
	_show_officer_callout("TACTICAL", "TIME-ON-TARGET SALVO LAUNCHING — 8 WARHEADS SYNCHRONIZED (+18% HIT)!", COLOR_PREDICTION)
	_refresh_offensive_salvo_status()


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
	if _combat_controller != null:
		var res: Dictionary = _combat_controller.issue_ew_decoy()
		if res.get("ok", false):
			if _audio != null:
				_audio.play_voice("ew_decoy_deployed", true)
			_show_officer_callout("EW", "DECOY DRONE DEPLOYED — FALSE FLAGSHIP WEDGE BLOOMING (+25% PD)!", COLOR_GHOST)
			_set_status("EW DECOY DRONE DEPLOYED (+25% PD & EW DEFLECTION)", COLOR_GHOST)
		else:
			_set_status(str(res.get("reason", "NO DECOYS")), COLOR_ALERT)
		_refresh_combat_engine_ui()
		return
	if not _mission_state.deploy_ew_decoy():
		return
	if _audio != null:
		_audio.play_click()
		_audio.play_voice("ew_decoy_deployed", true)
	_show_officer_callout("EW", "DECOY DRONE DEPLOYED — FALSE FLAGSHIP WEDGE BLOOMING (+25% PD)!", COLOR_GHOST)
	_refresh_ew_status()


func _order_crew_composure() -> void:
	if not _mission_state.order_crew_composure():
		return
	if _audio != null:
		_audio.play_click()
		_audio.play_voice("xo_composure")
	_show_officer_callout("XO", "STEADY ON THE BRIDGE — EXECUTE BY THE NUMBERS!", COLOR_FRIENDLY)
	_refresh_engineering_panel()


func _set_dc_priority(target: String) -> void:
	_mission_state.set_dc_priority(target)
	if _audio != null:
		_audio.play_click()
	_set_status("DAMAGE CONTROL PRIORITY SET TO: %s" % target.to_upper(), COLOR_GHOST)
	_refresh_engineering_panel()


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
	if _mission_state == null:
		return
	if is_instance_valid(_cic_log_button):
		_cic_log_button.text = "CIC LOG (%d)" % _mission_state.cic_log.size()
	if not is_instance_valid(_cic_log_text):
		return
	var lines: PackedStringArray = PackedStringArray()
	for entry in _mission_state.cic_log:
		lines.append("[T+%s] [%s] %s" % [entry["time_str"], entry["station"], entry["message"]])
	_cic_log_text.text = "\n".join(lines)


func _refresh_counter_missile_status() -> void:
	if _combat_controller != null:
		return
	var mag: Dictionary = _mission_state.get_magazine_summary()
	_update_tube_label(
		_counter_magazine_label,
		mag["counter_remaining"],
		mag["counter_max"],
		mag["counter_reload_remaining"],
		_mission_state.counter_missile_state == Mission01BridgeState.CounterMissileState.TRANSMITTING,
		_mission_state.mission_data.counter_missile_data.salvo_size
	)
	_counter_missile_button.disabled = not _mission_state.can_fire_counter_missile()
	var status_text: String = _mission_state.get_counter_missile_status_text()
	_counter_missile_status.text = status_text
	var status_color: Color = COLOR_MUTED
	if (
		status_text.begins_with("INCOMING MISSILE INTERCEPTED")
		or status_text.begins_with("SIDEWALL ABSORBED")
		or status_text.contains("POINT DEFENSE INTERCEPTED")
	):
		status_color = COLOR_FRIENDLY
	elif (
		status_text.begins_with("UNSHIELDED")
		or status_text.begins_with("FLAGSHIP DESTROYED")
		or status_text.begins_with("COUNTER-MISSILE MISSED")
		or status_text.begins_with("COUNTER-MISSILE SOLUTION FAILED")
	):
		status_color = COLOR_ALERT
	elif (
		status_text.begins_with("INTERCEPT ETA")
		or status_text.begins_with("COUNTER-MISSILE IN TRANSMISSION")
	):
		status_color = COLOR_PREDICTION
	_counter_missile_status.add_theme_color_override("font_color", status_color)


func _update_tube_label(
	label: Label,
	remaining: int,
	max_salvos: int,
	reload_remaining_seconds: float,
	is_transmitting: bool,
	salvo_size: int
) -> void:
	if remaining <= 0 and not is_transmitting:
		label.text = "TUBES: EMPTY  ·  MAGAZINE: 0/%d SALVOS (DEPLETED)" % max_salvos
		label.add_theme_color_override("font_color", COLOR_ALERT)
	elif is_transmitting:
		label.text = "TUBES: FIRING SEQUENCE  ·  MAGAZINE: %d/%d LEFT" % [remaining, max_salvos]
		label.add_theme_color_override("font_color", COLOR_PREDICTION)
	elif reload_remaining_seconds > 0.0:
		label.text = "TUBES: RELOADING %s  ·  MAGAZINE: %d/%d LEFT" % [
			_format_duration(reload_remaining_seconds),
			remaining,
			max_salvos
		]
		label.add_theme_color_override("font_color", COLOR_PREDICTION)
	else:
		label.text = "TUBES: READY (×%d MSL)  ·  MAGAZINE: %d/%d SALVOS" % [
			salvo_size,
			remaining,
			max_salvos
		]
		label.add_theme_color_override("font_color", COLOR_FRIENDLY)


func _hail_selected_contact() -> void:
	if not _mission_state.hail_contact(_selected_contact):
		_set_status("HAIL ALREADY IN TRANSIT OR CONTACT UNAVAILABLE", COLOR_MUTED)
		return
	var selected_def: Dictionary = _mission_state.get_contact_definition(_selected_contact)
	_set_status(
		"FLAG COMMS HAILING %s  ·  LIGHT-SPEED RTT %s"
		% [selected_def["title"], _format_duration(_mission_state.get_hail_round_trip_seconds(_selected_contact))],
		COLOR_GHOST
	)
	_refresh_order_status()


func _issue_escort_screen_order() -> void:
	if not _mission_state.issue_escort_screen_order():
		if not _mission_state.is_battle_stations():
			_set_status("RAISE BATTLE STATIONS BEFORE ORDERING AN ESCORT SCREEN", COLOR_ALERT)
		else:
			_set_status("ESCORT SCREEN ORDER ALREADY ISSUED", COLOR_MUTED)
		return
	if _audio != null:
		_audio.play_voice("spitfire_screen_ack")
	_show_officer_callout("RANS SPITFIRE", "SPITFIRE ACTUAL — MOVING TO FORWARD SCREEN POSITION, AYE!", COLOR_FRIENDLY)
	_refresh_order_status()


func _dispatch_marine_boarding() -> void:
	if _combat_controller != null:
		var res: Dictionary = _combat_controller.issue_marine_boarding()
		if not res.get("ok", false):
			_set_status(str(res.get("reason", "BOARDING UNAVAILABLE")), COLOR_MUTED)
			return
		_show_officer_callout("FLAG COMMS", "RANS TALON-1 LAUNCHED — BOARDING SURRENDERED VESSEL FOR INTEL!", COLOR_PREDICTION)
		_set_status("RANS TALON-1 DISPATCHED — BOARDING SURRENDERED VESSEL FOR INTEL", COLOR_PREDICTION)
		_refresh_combat_engine_ui()
		return
	if not _mission_state.dispatch_marine_boarding():
		_set_status(_mission_state.get_boarding_status_text(), COLOR_MUTED)
		return
	_set_status("RANS TALON-1 DISPATCHED — BOARDING SURRENDERED CRUISER FOR INTEL", COLOR_PREDICTION)
	_refresh_order_status()
	_refresh_station_buttons()


func _scan_selected_transponder() -> void:
	if _combat_controller != null:
		var res: Dictionary = _combat_controller.issue_transponder_scan(_selected_contact)
		if res.get("ok", false):
			var msg: String = "SPOOFED TRANSPONDER UNMASKED — HOSTILE Q-SHIP!" if bool(res.get("unmasked", false)) else "TRANSPONDER VERIFIED AUTHENTIC."
			_show_officer_callout("EW / SPECTRE", msg, COLOR_ALERT if bool(res.get("unmasked", false)) else COLOR_GHOST)
			_set_status(msg, COLOR_ALERT if bool(res.get("unmasked", false)) else COLOR_GHOST)
		else:
			_set_status(str(res.get("reason", "TRANSPONDER SCAN UNAVAILABLE")), COLOR_MUTED)
		return
	var result: String = _mission_state.scan_transponder(_selected_contact)
	if result.is_empty():
		_set_status("TRANSPONDER SCAN UNAVAILABLE (MOVE WITHIN 4.0 LM)", COLOR_MUTED)
		return
	if _audio != null:
		_audio.play_click()
	var col: Color = COLOR_ALERT if _mission_state.gamma_unmasked and _selected_contact == "cruisers" else COLOR_GHOST
	_show_officer_callout("EW / SPECTRE", result, col)
	_set_status(result, col)
	_sync_all_ui()


func _plot_custom_waypoint(target_lm: Vector2) -> void:
	if _combat_controller != null:
		var flag_id: String = _combat_controller.flagship_id
		var flag_pos: Vector2 = _combat_controller.engine.get_unit_position_lm(flag_id)
		var world_lm: Vector2 = flag_pos + target_lm
		if _combat_controller.issue_waypoint(world_lm):
			_engine_active_course_label = "CUSTOM NAV WAYPOINT (%.1f lm)" % target_lm.length()
			if _audio != null:
				_audio.play_click()
			_set_status("HELM PLOTTED CUSTOM WAYPOINT (%.1f lm bearing)" % target_lm.length(), COLOR_PREDICTION)
			_refresh_combat_engine_ui()
		return
	if not _mission_state.plot_custom_waypoint_lm(target_lm):
		return
	_set_status(
		"HELM PLOTTED WAYPOINT (%.1f, %.1f lm)  ·  THROTTLE %.0f%%" % [
			target_lm.x,
			target_lm.y,
			_mission_state.flagship_throttle * 100.0
		],
		COLOR_PREDICTION
	)
	_refresh_tactical_picture()
	_refresh_order_status()
	_refresh_defense_status()


func _set_flagship_throttle(val: float) -> void:
	_mission_state.set_flagship_throttle(val)
	_set_status("ENGINE THROTTLE SET TO %.0f%%" % (val * 100.0), COLOR_FRIENDLY)
	_refresh_order_status()
	_refresh_tactical_picture()


func _order_turnover_brake() -> void:
	if _combat_controller != null:
		var flag_id: String = _combat_controller.flagship_id
		var flag_pos: Vector2 = _combat_controller.engine.get_unit_position_lm(flag_id)
		_combat_controller.issue_waypoint(flag_pos)
		_engine_active_course_label = "FLIP-AND-BURN RETROGRADE BRAKING"
		if _audio != null:
			_audio.play_click()
		_show_officer_callout("HELM", "EXECUTING FLIP-AND-BURN RETROGRADE BRAKING!", COLOR_PREDICTION)
		_set_status("HELM EXECUTING FLIP-AND-BURN RETROGRADE BRAKING", COLOR_PREDICTION)
		_refresh_combat_engine_ui()
		return
	if not _mission_state.order_turnover_brake():
		return
	_set_status("HELM EXECUTING FLIP-AND-BURN RETROGRADE BRAKING", COLOR_PREDICTION)
	_refresh_order_status()
	_refresh_tactical_picture()


func _fire_counter_missile() -> void:
	if _combat_controller != null:
		if not _mission_state.is_battle_stations():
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
		return
	var target_wave: String = (
		_selected_contact.substr(14)
		if _selected_contact.begins_with("inbound_salvo:")
		else ""
	)
	if not _mission_state.fire_counter_missile(target_wave):
		_set_status(_mission_state.get_counter_missile_status_text(), COLOR_ALERT)
		return
	if not _selected_contact.begins_with("inbound_salvo"):
		_select_contact("inbound_salvo")
	_refresh_counter_missile_status()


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
	if _combat_controller == null and _mission_state != null and _mission_state.is_mission_over():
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


func _queue_order(message: String) -> void:
	_set_status("ORDER QUEUED  ·  " + message, COLOR_PREDICTION)


func _select_station(station: String) -> void:
	if station == "TACTICAL" and not _mission_state.is_battle_stations():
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
	if station == "FLAG COMMS":
		_mission_state.mark_hail_read()
	if _holotank != null:
		_holotank.set_intercept_preview(station == "ASTROGATOR", "")
	_refresh_station_buttons()


func _refresh_station_buttons() -> void:
	var ew: Dictionary = _mission_state.get_ew_summary()
	var defense: Dictionary = _mission_state.get_defense_summary()
	var gq_on: bool = _mission_state.is_battle_stations()
	if not gq_on and _selected_station == "TACTICAL":
		_selected_station = "ASTROGATOR"
		for v_name in _station_views:
			_station_views[v_name].visible = (v_name == _selected_station)
	for station in _station_buttons:
		var button: Button = _station_buttons[station]
		if station == "TACTICAL":
			button.disabled = not gq_on
			button.tooltip_text = "Sound BATTLE STATIONS (top bar) to man Tactical Station." if not gq_on else "Weapons, missile salvos, and point-defense coordination."
		var badge: String = ""
		var badge_color: Color = COLOR_PANEL_EDGE
		match station:
			"TACTICAL":
				if (
					_mission_state.can_fire_counter_missile()
					or _mission_state.counter_missile_state == Mission01BridgeState.CounterMissileState.IN_FLIGHT
					or _mission_state.counter_missile_state == Mission01BridgeState.CounterMissileState.TRANSMITTING
				):
					badge = " !"
					badge_color = COLOR_ALERT
				elif (
					_mission_state.can_fire_offensive_salvo()
					or _mission_state.offensive_missile_state == Mission01BridgeState.OffensiveMissileState.IN_FLIGHT
					or _mission_state.offensive_missile_state == Mission01BridgeState.OffensiveMissileState.TRANSMITTING
				):
					badge = " •"
					badge_color = COLOR_GHOST
			"EW":
				if ew["enemy_counter_ew_active"]:
					badge = " !"
					badge_color = COLOR_ALERT
				elif ew["sensor_order_status"] == "TRANSMITTING" or ew["sensor_mode"] == "ACTIVE":
					badge = " •"
					badge_color = COLOR_PREDICTION
			"ASTROGATOR":
				if defense["aspect_order_status"] == "TRANSMITTING":
					badge = " •"
					badge_color = COLOR_PREDICTION
				elif _mission_state.is_battle_stations() and not defense["aspect_shielded"]:
					badge = " !"
					badge_color = COLOR_ALERT
			"FLAG COMMS":
				var screen_status: String = _mission_state.get_screen_order_status()
				var hail_info: Dictionary = _mission_state.get_hail_summary()
				var b_state: String = _mission_state.get_boarding_status_name()
				var eng_can_board: bool = _combat_controller != null and _combat_controller.can_dispatch_marines()
				if hail_info["unread"] or _mission_state.can_dispatch_marines() or eng_can_board:
					badge = " !"
					badge_color = COLOR_ALERT
				elif (
					screen_status == "TRANSMITTING"
					or hail_info["state"] == "IN_TRANSIT"
					or b_state in ["SHUTTLE_LAUNCHED", "DOCKING", "SECURING_SHIP"]
				):
					badge = " •"
					badge_color = COLOR_PREDICTION
				elif screen_status == "ACTIVE" and not _mission_state.is_escort_screen_formation_established():
					badge = " •"
					badge_color = COLOR_FRIENDLY
			"ENGINEERING":
				var eng_s: Dictionary = _mission_state.get_engineering_summary()
				var eng_tubes_dmg: bool = false
				var eng_tubes_rep: bool = false
				if _combat_controller != null:
					var fl_eng = _combat_controller.engine.get_unit(_combat_controller.flagship_id)
					if fl_eng != null:
						eng_tubes_dmg = fl_eng.strike_tubes_damaged > 0
						eng_tubes_rep = _combat_controller.eng_tube_repair_active
				if defense["hull_hp"] < defense["max_hull_hp"] or eng_s["reactor_heat"] >= 80.0 or (eng_tubes_dmg and not eng_tubes_rep):
					badge = " !"
					badge_color = COLOR_ALERT
				elif eng_tubes_rep or eng_s["can_sidewall_boost"] or eng_s["overdrive_active"] or eng_s["damage_control_active"] or eng_s["sidewall_boost_active"]:
					badge = " •"
					badge_color = COLOR_GHOST if (eng_tubes_rep or eng_s["can_sidewall_boost"]) else COLOR_PREDICTION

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
