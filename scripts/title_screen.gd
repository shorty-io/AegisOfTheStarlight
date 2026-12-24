extends Control

const CommanderProfileRef = preload("res://scripts/resources/commander_profile.gd")

const COLOR_BG: Color = Color(0.018, 0.030, 0.048, 1.0)
const COLOR_PANEL: Color = Color(0.040, 0.068, 0.106, 0.96)
const COLOR_PANEL_DARK: Color = Color(0.025, 0.045, 0.072, 0.96)
const COLOR_EDGE: Color = Color(0.18, 0.38, 0.54, 0.95)
const COLOR_TEXT: Color = Color(0.91, 0.96, 1.0)
const COLOR_MUTED: Color = Color(0.56, 0.70, 0.80)
const COLOR_CYAN: Color = Color(0.32, 0.86, 1.0)
const COLOR_GOLD: Color = Color(1.0, 0.82, 0.36)
const COLOR_GREEN: Color = Color(0.32, 0.92, 0.68)
const COLOR_ALERT: Color = Color(0.96, 0.34, 0.32)

var _backdrop: Control
var _landing_view: Control
var _dossier_view: Control

# Working profile being edited in the Officer Dossier view
var _draft_profile: Resource = null
var _selected_preset_idx: int = 0

# Landing widgets
var _continue_card: PanelContainer
var _continue_portrait: TextureRect
var _continue_name_label: Label
var _continue_meta_label: Label
var _continue_btn: Button
var _sector_map_btn: Button

# Dossier widgets
var _preset_buttons: Array[Button] = []
var _preview_portrait: TextureRect
var _preview_name_label: Label
var _preview_pronoun_label: Label
var _preview_style_title: Label
var _preview_style_perk: Label
var _preview_bio_label: Label
var _name_input: LineEdit
var _gender_buttons: Dictionary = {}
var _portrait_buttons: Dictionary = {}
var _portrait_scroll: ScrollContainer
var _portrait_toggle_btn: Button
var _show_all_portraits: bool = false
var _style_buttons: Dictionary = {}
var _custom_img_status: Label
var _file_dialog: FileDialog


class StarfieldBackdrop extends Control:
	var elapsed: float = 0.0
	var _stars: Array[Dictionary] = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 14022026
		for _i in range(130):
			_stars.append({
				"x": rng.randf(),
				"y": rng.randf(),
				"r": rng.randf_range(0.7, 2.1),
				"a": rng.randf_range(0.18, 0.75),
				"tw": rng.randf_range(0.6, 2.2)
			})

	func _process(delta: float) -> void:
		elapsed += delta
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 2.0 or h <= 2.0:
			return
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.014, 0.025, 0.042, 1.0), true)

		# Subtle tactical radar rings centered behind the title
		var cx: float = w * 0.5
		var cy: float = h * 0.46
		for rad in [180.0, 320.0, 480.0, 660.0]:
			draw_arc(Vector2(cx, cy), rad, 0.0, TAU, 96, Color(0.22, 0.56, 0.76, 0.075), 1.2)
		draw_line(Vector2(0.0, cy), Vector2(w, cy), Color(0.22, 0.56, 0.76, 0.05), 1.0)
		draw_line(Vector2(cx, 0.0), Vector2(cx, h), Color(0.22, 0.56, 0.76, 0.05), 1.0)

		# Slow radar sweep line
		var ang: float = fmod(elapsed * 0.14, TAU)
		var sweep_end: Vector2 = Vector2(cx + cos(ang) * 660.0, cy + sin(ang) * 660.0)
		draw_line(Vector2(cx, cy), sweep_end, Color(0.32, 0.86, 1.0, 0.12), 1.6)

		# Drifting starfield
		for s in _stars:
			var sx: float = fmod(float(s["x"]) * w + elapsed * (3.0 * float(s["r"])), w)
			var sy: float = float(s["y"]) * h
			var pulse: float = 0.72 + 0.28 * sin(elapsed * float(s["tw"]) + sx * 0.01)
			var col: Color = Color(0.76, 0.90, 1.0, float(s["a"]) * pulse)
			draw_circle(Vector2(sx, sy), float(s["r"]), col)


class HoloScanlineOverlay extends Control:
	var elapsed: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		elapsed += delta
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 2.0 or h <= 2.0:
			return
		var y: float = 0.0
		while y < h:
			draw_line(Vector2(0.0, y), Vector2(w, y), Color(0.0, 0.08, 0.14, 0.16), 1.0)
			y += 3.0
		var scan_y: float = fmod(elapsed * 38.0, h + 30.0) - 15.0
		draw_rect(Rect2(0.0, scan_y, w, 10.0), Color(0.30, 0.86, 1.0, 0.08), true)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_draft_profile = CommanderProfileRef.from_preset(0)
	_build_ui()
	_refresh_landing_state()
	_apply_preset(0)
	_show_landing()


func _get_campaign() -> Node:
	return get_node_or_null("/root/CampaignState")


func _make_style(bg: Color, border: Color, radius: int = 6, pad: int = 10) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb


func _make_label(text: String, font_size: int = 13, color: Color = COLOR_TEXT) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _make_button(text: String, accent: Color, font_size: int = 13) -> Button:
	var btn: Button = Button.new()
	btn.text = text
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", COLOR_TEXT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_stylebox_override("normal", _make_style(Color(0.045, 0.082, 0.128, 0.96), accent, 6, 10))
	btn.add_theme_stylebox_override("hover", _make_style(Color(0.075, 0.135, 0.205, 0.98), accent.lightened(0.2), 6, 10))
	btn.add_theme_stylebox_override("pressed", _make_style(Color(0.032, 0.060, 0.095, 0.98), accent, 6, 10))
	btn.add_theme_stylebox_override("disabled", _make_style(Color(0.030, 0.045, 0.065, 0.70), Color(0.14, 0.22, 0.30, 0.6), 6, 10))
	return btn


func _build_ui() -> void:
	_backdrop = StarfieldBackdrop.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)

	_build_landing_view()
	_build_dossier_view()

	_file_dialog = FileDialog.new()
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.title = "Import Custom Commander Portrait"
	_file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Image Files"])
	_file_dialog.file_selected.connect(_on_custom_portrait_selected)
	add_child(_file_dialog)


func _build_landing_view() -> void:
	_landing_view = CenterContainer.new()
	_landing_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_landing_view)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(760.0, 0.0)
	card.add_theme_stylebox_override("panel", _make_style(COLOR_PANEL, COLOR_EDGE, 10, 28))
	_landing_view.add_child(card)

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	card.add_child(col)

	var eyebrow: Label = _make_label("REPUBLIC OF ALCYONE NAVY  //  HIGHGATE COMMAND", 12, COLOR_CYAN)
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(eyebrow)

	var title: Label = _make_label("AEGIS OF THE STARLIGHT", 34, COLOR_TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)

	var subtitle: Label = _make_label("NEWTONIAN TACTICAL FLEET COMMAND  ·  TASK GROUP 14.2  ·  RANS WARSPITE (CL-14)", 12, COLOR_GOLD)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(subtitle)

	var sep: HSeparator = HSeparator.new()
	col.add_child(sep)

	# Saved Campaign Resume Card (visible when a campaign save exists)
	_continue_card = PanelContainer.new()
	_continue_card.add_theme_stylebox_override("panel", _make_style(COLOR_PANEL_DARK, COLOR_GREEN.darkened(0.25), 8, 14))
	col.add_child(_continue_card)

	var crow: HBoxContainer = HBoxContainer.new()
	crow.add_theme_constant_override("separation", 14)
	_continue_card.add_child(crow)

	var p_frame: PanelContainer = PanelContainer.new()
	p_frame.custom_minimum_size = Vector2(80.0, 80.0)
	p_frame.add_theme_stylebox_override("panel", _make_style(Color(0.015, 0.03, 0.05), COLOR_CYAN, 6, 2))
	crow.add_child(p_frame)

	_continue_portrait = TextureRect.new()
	_continue_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_continue_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_continue_portrait.custom_minimum_size = Vector2(74.0, 74.0)
	p_frame.add_child(_continue_portrait)

	var cinfo: VBoxContainer = VBoxContainer.new()
	cinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cinfo.add_theme_constant_override("separation", 4)
	crow.add_child(cinfo)

	var ctag: Label = _make_label("ACTIVE COMMISSION ON RECORD", 10, COLOR_GREEN)
	cinfo.add_child(ctag)
	_continue_name_label = _make_label("CAPT. ELENA VASQUEZ  ·  THE TACTICIAN", 16, COLOR_TEXT)
	cinfo.add_child(_continue_name_label)
	_continue_meta_label = _make_label("NEXT DEPLOYMENT: MISSION 01 — DIPLOMATIC IMMUNITY", 11, COLOR_MUTED)
	_continue_meta_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cinfo.add_child(_continue_meta_label)

	# Action Buttons
	var btn_col: VBoxContainer = VBoxContainer.new()
	btn_col.add_theme_constant_override("separation", 10)
	col.add_child(btn_col)

	var cont_row: HBoxContainer = HBoxContainer.new()
	cont_row.add_theme_constant_override("separation", 10)
	btn_col.add_child(cont_row)

	_continue_btn = _make_button("CONTINUE CAMPAIGN  →", COLOR_GREEN, 15)
	_continue_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_continue_btn.custom_minimum_size = Vector2(0.0, 46.0)
	_continue_btn.pressed.connect(_on_continue_pressed)
	cont_row.add_child(_continue_btn)

	_sector_map_btn = _make_button("SECTOR ATLAS", COLOR_CYAN, 13)
	_sector_map_btn.custom_minimum_size = Vector2(180.0, 46.0)
	_sector_map_btn.pressed.connect(_on_sector_map_pressed)
	cont_row.add_child(_sector_map_btn)

	var new_btn: Button = _make_button("NEW CAMPAIGN  —  SELECT COMMANDER", COLOR_GOLD, 15)
	new_btn.custom_minimum_size = Vector2(0.0, 46.0)
	new_btn.pressed.connect(_show_dossier)
	btn_col.add_child(new_btn)

	var quit_btn: Button = _make_button("EXIT TO DESKTOP", COLOR_EDGE, 12)
	quit_btn.custom_minimum_size = Vector2(0.0, 36.0)
	quit_btn.pressed.connect(func() -> void: get_tree().quit())
	btn_col.add_child(quit_btn)


func _build_dossier_view() -> void:
	_dossier_view = MarginContainer.new()
	_dossier_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dossier_view.add_theme_constant_override("margin_left", 28)
	_dossier_view.add_theme_constant_override("margin_right", 28)
	_dossier_view.add_theme_constant_override("margin_top", 20)
	_dossier_view.add_theme_constant_override("margin_bottom", 20)
	add_child(_dossier_view)

	var root_col: VBoxContainer = VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 12)
	_dossier_view.add_child(root_col)

	# Top Header
	var header: PanelContainer = PanelContainer.new()
	header.add_theme_stylebox_override("panel", _make_style(COLOR_PANEL, COLOR_EDGE, 8, 12))
	root_col.add_child(header)

	var hrow: HBoxContainer = HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 12)
	header.add_child(hrow)

	var htitle_col: VBoxContainer = VBoxContainer.new()
	htitle_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	htitle_col.add_theme_constant_override("separation", 2)
	htitle_col.add_child(_make_label("RANS OFFICER DOSSIER  //  NEW CAMPAIGN COMMAND ASSIGNMENT", 17, COLOR_GOLD))
	htitle_col.add_child(_make_label("Choose a preset Republic Navy Captain or customize your Name, Gender, Portrait, and Command Style.", 11, COLOR_MUTED))
	hrow.add_child(htitle_col)

	var back_btn: Button = _make_button("← BACK TO TITLE", COLOR_EDGE, 12)
	back_btn.custom_minimum_size = Vector2(148.0, 34.0)
	back_btn.pressed.connect(_show_landing)
	hrow.add_child(back_btn)

	# 3-Column Body
	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	root_col.add_child(body)

	# --- COLUMN 1: PRESET OFFICERS ---
	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(310.0, 0.0)
	left_panel.add_theme_stylebox_override("panel", _make_style(COLOR_PANEL, COLOR_EDGE, 8, 12))
	body.add_child(left_panel)

	var left_col: VBoxContainer = VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 8)
	left_panel.add_child(left_col)
	left_col.add_child(_make_label("COMMISSIONED PRESETS", 12, COLOR_CYAN))

	var preset_scroll: ScrollContainer = ScrollContainer.new()
	preset_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.add_child(preset_scroll)

	var preset_list: VBoxContainer = VBoxContainer.new()
	preset_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preset_list.add_theme_constant_override("separation", 8)
	preset_scroll.add_child(preset_list)

	_preset_buttons.clear()
	for i in range(CommanderProfileRef.PRESET_COMMANDERS.size()):
		var p: Dictionary = CommanderProfileRef.PRESET_COMMANDERS[i]
		var st_def: Dictionary = CommanderProfileRef.COMMAND_STYLES.get(str(p.get("command_style", "tactician")), {})
		var g_def: Dictionary = CommanderProfileRef.GENDER_DEFS.get(str(p.get("gender", "female")), {})
		var btn: Button = _make_button(
			"CAPT. %s\n%s  ·  %s" % [
				str(p.get("commander_name", "")).to_upper(),
				str(g_def.get("pronouns", "")),
				str(st_def.get("title", ""))
			],
			COLOR_EDGE,
			12
		)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0.0, 58.0)
		var idx: int = i
		btn.pressed.connect(func() -> void: _apply_preset(idx))
		preset_list.add_child(btn)
		_preset_buttons.append(btn)

	# --- COLUMN 2: LIVE HOLO-DOSSIER PREVIEW ---
	var center_panel: PanelContainer = PanelContainer.new()
	center_panel.custom_minimum_size = Vector2(360.0, 0.0)
	center_panel.add_theme_stylebox_override("panel", _make_style(COLOR_PANEL, COLOR_CYAN.darkened(0.2), 8, 16))
	body.add_child(center_panel)

	var center_col: VBoxContainer = VBoxContainer.new()
	center_col.add_theme_constant_override("separation", 10)
	center_panel.add_child(center_col)

	var prev_tag: Label = _make_label("LIVE SUBSPACE IDENTITY PREVIEW", 11, COLOR_CYAN)
	prev_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_col.add_child(prev_tag)

	var p_center: CenterContainer = CenterContainer.new()
	center_col.add_child(p_center)

	var portrait_box: PanelContainer = PanelContainer.new()
	portrait_box.custom_minimum_size = Vector2(236.0, 236.0)
	portrait_box.add_theme_stylebox_override("panel", _make_style(Color(0.015, 0.030, 0.048), COLOR_CYAN, 8, 4))
	p_center.add_child(portrait_box)

	var p_stack: Control = Control.new()
	p_stack.custom_minimum_size = Vector2(226.0, 226.0)
	portrait_box.add_child(p_stack)

	_preview_portrait = TextureRect.new()
	_preview_portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_preview_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	p_stack.add_child(_preview_portrait)

	var scan: HoloScanlineOverlay = HoloScanlineOverlay.new()
	scan.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p_stack.add_child(scan)

	_preview_name_label = _make_label("CAPT. ELENA VASQUEZ", 20, COLOR_TEXT)
	_preview_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_col.add_child(_preview_name_label)

	_preview_pronoun_label = _make_label("SHE / HER  ·  ADDRESSED AS \"MA'AM\"  ·  RANS WARSPITE", 11, COLOR_MUTED)
	_preview_pronoun_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_pronoun_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	center_col.add_child(_preview_pronoun_label)

	var style_card: PanelContainer = PanelContainer.new()
	style_card.add_theme_stylebox_override("panel", _make_style(COLOR_PANEL_DARK, COLOR_GOLD.darkened(0.25), 6, 10))
	center_col.add_child(style_card)

	var scol: VBoxContainer = VBoxContainer.new()
	scol.add_theme_constant_override("separation", 4)
	style_card.add_child(scol)
	_preview_style_title = _make_label("COMMAND STYLE: THE TACTICIAN", 13, COLOR_GOLD)
	scol.add_child(_preview_style_title)
	_preview_style_perk = _make_label("TACTICAL PERK: +8% EW Track Quality", 12, COLOR_GREEN)
	scol.add_child(_preview_style_perk)

	_preview_bio_label = _make_label("", 11, COLOR_MUTED)
	_preview_bio_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_bio_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_col.add_child(_preview_bio_label)

	# --- COLUMN 3: CUSTOMIZATION CONTROLS ---
	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", _make_style(COLOR_PANEL, COLOR_EDGE, 8, 14))
	body.add_child(right_panel)

	var r_scroll: ScrollContainer = ScrollContainer.new()
	r_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.add_child(r_scroll)

	var right_col: VBoxContainer = VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 12)
	r_scroll.add_child(right_col)

	# 1. Name
	right_col.add_child(_make_label("1. COMMANDER NAME", 12, COLOR_CYAN))
	_name_input = LineEdit.new()
	_name_input.placeholder_text = "Enter Captain Name..."
	_name_input.max_length = 32
	_name_input.custom_minimum_size = Vector2(0.0, 36.0)
	_name_input.add_theme_font_size_override("font_size", 14)
	_name_input.add_theme_stylebox_override("normal", _make_style(COLOR_PANEL_DARK, COLOR_EDGE, 6, 8))
	_name_input.add_theme_stylebox_override("focus", _make_style(COLOR_PANEL_DARK, COLOR_CYAN, 6, 8))
	_name_input.text_changed.connect(_on_name_changed)
	right_col.add_child(_name_input)

	# 2. Gender / Form of Address
	right_col.add_child(_make_label("2. GENDER & BRIDGE SALUTATION", 12, COLOR_CYAN))
	var grow: HBoxContainer = HBoxContainer.new()
	grow.add_theme_constant_override("separation", 8)
	right_col.add_child(grow)
	for gid in ["female", "male", "non_binary"]:
		var gd: Dictionary = CommanderProfileRef.GENDER_DEFS[gid]
		var gbtn: Button = _make_button(
			"%s\n%s · \"%s\"" % [str(gd["label"]), str(gd["pronouns"]), str(gd["salutation"])],
			COLOR_EDGE,
			11
		)
		gbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gbtn.custom_minimum_size = Vector2(0.0, 48.0)
		var g_key: String = gid
		gbtn.pressed.connect(func() -> void: _set_gender(g_key))
		grow.add_child(gbtn)
		_gender_buttons[gid] = gbtn

	# 3. Portrait Picker + Custom Import
	var prow_hdr: HBoxContainer = HBoxContainer.new()
	prow_hdr.add_theme_constant_override("separation", 8)
	right_col.add_child(prow_hdr)
	var plbl: Label = _make_label("3. OFFICER PORTRAIT", 12, COLOR_CYAN)
	plbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prow_hdr.add_child(plbl)

	_portrait_toggle_btn = _make_button("ALL PORTRAITS (%d)" % CommanderProfileRef.PORTRAIT_IDS.size(), COLOR_CYAN, 11)
	_portrait_toggle_btn.custom_minimum_size = Vector2(154.0, 28.0)
	_portrait_toggle_btn.pressed.connect(_on_toggle_all_portraits)
	prow_hdr.add_child(_portrait_toggle_btn)

	var import_btn: Button = _make_button("IMPORT CUSTOM IMAGE...", COLOR_GOLD, 11)
	import_btn.custom_minimum_size = Vector2(174.0, 28.0)
	import_btn.pressed.connect(func() -> void: _file_dialog.popup_centered_ratio(0.6))
	prow_hdr.add_child(import_btn)

	_portrait_scroll = ScrollContainer.new()
	_portrait_scroll.custom_minimum_size = Vector2(0.0, 82.0)
	_portrait_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_col.add_child(_portrait_scroll)

	var pgrid: GridContainer = GridContainer.new()
	pgrid.columns = 6
	pgrid.add_theme_constant_override("h_separation", 8)
	pgrid.add_theme_constant_override("v_separation", 8)
	_portrait_scroll.add_child(pgrid)

	for pid in CommanderProfileRef.PORTRAIT_IDS:
		var pbtn: Button = _make_button("", COLOR_EDGE, 10)
		pbtn.custom_minimum_size = Vector2(72.0, 72.0)
		pbtn.expand_icon = true
		pbtn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var tex: Texture2D = CommanderProfileRef.load_portrait_by_id(pid)
		if tex != null:
			pbtn.icon = tex
		var p_key: String = pid
		pbtn.pressed.connect(func() -> void: _set_portrait(p_key))
		pgrid.add_child(pbtn)
		_portrait_buttons[pid] = pbtn

	_custom_img_status = _make_label("Showing 6 looks for this officer. Toggle ALL PORTRAITS to browse the full fleet gallery or import a custom image.", 10, COLOR_MUTED)
	right_col.add_child(_custom_img_status)

	# 4. Personality / Command Style
	right_col.add_child(_make_label("4. PERSONALITY & COMMAND STYLE", 12, COLOR_CYAN))
	var sgrid: GridContainer = GridContainer.new()
	sgrid.columns = 2
	sgrid.add_theme_constant_override("h_separation", 8)
	sgrid.add_theme_constant_override("v_separation", 8)
	right_col.add_child(sgrid)

	for sid in ["tactician", "aggressor", "guardian", "diplomat"]:
		var sd: Dictionary = CommanderProfileRef.COMMAND_STYLES[sid]
		var sbtn: Button = _make_button(
			"%s\n%s\n[%s]" % [str(sd["title"]), str(sd["tagline"]), str(sd["perk_short"])],
			COLOR_EDGE,
			11
		)
		sbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		sbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sbtn.custom_minimum_size = Vector2(0.0, 74.0)
		var s_key: String = sid
		sbtn.pressed.connect(func() -> void: _set_command_style(s_key))
		sgrid.add_child(sbtn)
		_style_buttons[sid] = sbtn

	# Footer CTA
	var footer: PanelContainer = PanelContainer.new()
	footer.add_theme_stylebox_override("panel", _make_style(COLOR_PANEL, COLOR_EDGE, 8, 10))
	root_col.add_child(footer)

	var frow: HBoxContainer = HBoxContainer.new()
	frow.add_theme_constant_override("separation", 12)
	footer.add_child(frow)

	var fnote: Label = _make_label("Starting a new campaign initializes Mission 01: Diplomatic Immunity with your chosen commander.", 11, COLOR_MUTED)
	fnote.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frow.add_child(fnote)

	var launch_btn: Button = _make_button("ASSUME COMMAND  —  LAUNCH CAMPAIGN  →", COLOR_GREEN, 14)
	launch_btn.custom_minimum_size = Vector2(340.0, 42.0)
	launch_btn.pressed.connect(_on_assume_command_pressed)
	frow.add_child(launch_btn)


func _show_landing() -> void:
	_landing_view.visible = true
	_dossier_view.visible = false
	_refresh_landing_state()


func _show_dossier() -> void:
	_landing_view.visible = false
	_dossier_view.visible = true
	_refresh_dossier_ui()


func _refresh_landing_state() -> void:
	var camp: Node = _get_campaign()
	var has_save: bool = camp != null and bool(camp.has_saved_campaign)
	_continue_card.visible = has_save
	_continue_btn.disabled = not has_save
	_sector_map_btn.visible = has_save
	if not has_save:
		_continue_btn.text = "CONTINUE CAMPAIGN (NO SAVE ON RECORD)"
		return
	_continue_btn.text = "CONTINUE CAMPAIGN  →"
	var prof = camp.get_commander()
	_continue_portrait.texture = prof.load_portrait_texture()
	_continue_name_label.text = "%s  ·  %s" % [prof.get_short_title(), prof.get_style_title()]
	var mdef: Dictionary = camp.get_mission_definition(camp.active_mission_id)
	var mtitle: String = str(mdef.get("title", "MISSION 01: DIPLOMATIC IMMUNITY"))
	var cleared: int = camp.completed_missions.size()
	_continue_meta_label.text = "ACTIVE DEPLOYMENT: %s  ·  MISSIONS CLEARED: %d  ·  PERK: %s" % [
		mtitle, cleared, prof.get_style_perk_short()
	]


func _apply_preset(index: int) -> void:
	_selected_preset_idx = clampi(index, 0, CommanderProfileRef.PRESET_COMMANDERS.size() - 1)
	_draft_profile = CommanderProfileRef.from_preset(_selected_preset_idx)
	if is_instance_valid(_name_input):
		_name_input.text = _draft_profile.commander_name
	_refresh_dossier_ui()


func _on_name_changed(new_text: String) -> void:
	if _draft_profile != null:
		_draft_profile.commander_name = new_text
		_refresh_preview_only()


func _set_gender(gender_id: String) -> void:
	if _draft_profile != null:
		_draft_profile.gender = gender_id
		_refresh_dossier_ui()


func _set_portrait(pid: String) -> void:
	if _draft_profile != null:
		_draft_profile.portrait_id = pid
		_draft_profile.custom_portrait_path = ""
		_custom_img_status.text = "Portrait selected: %s" % pid
		_refresh_dossier_ui()


func _on_toggle_all_portraits() -> void:
	_show_all_portraits = not _show_all_portraits
	_refresh_dossier_ui()


func _set_command_style(style_id: String) -> void:
	if _draft_profile != null:
		_draft_profile.command_style = style_id
		_refresh_dossier_ui()


func _on_custom_portrait_selected(file_path: String) -> void:
	if _draft_profile == null or file_path.is_empty():
		return
	var img: Image = Image.new()
	if img.load(file_path) != OK or img.is_empty():
		_custom_img_status.text = "Could not load image file. Please select a valid PNG/JPG/WEBP."
		return
	var dest_path: String = "user://commander_portrait.png"
	if img.save_png(dest_path) == OK:
		_draft_profile.portrait_id = "custom"
		_draft_profile.custom_portrait_path = dest_path
		_custom_img_status.text = "Custom portrait imported: %s" % file_path.get_file()
		_refresh_dossier_ui()


func _refresh_preview_only() -> void:
	if _draft_profile == null:
		return
	_preview_portrait.texture = _draft_profile.load_portrait_texture()
	_preview_name_label.text = _draft_profile.get_short_title()
	_preview_pronoun_label.text = "%s  ·  ADDRESSED AS \"%s\"  ·  RANS WARSPITE (CL-14)" % [
		_draft_profile.get_pronouns_label().to_upper(),
		_draft_profile.get_salutation().to_upper()
	]
	var accent: Color = _draft_profile.get_style_accent()
	_preview_style_title.text = "COMMAND STYLE: %s" % _draft_profile.get_style_title()
	_preview_style_title.add_theme_color_override("font_color", accent)
	_preview_style_perk.text = "TACTICAL PERK: %s" % _draft_profile.get_style_perk_short()
	var style_note: String = str(_draft_profile.get_style_def().get("bio_note", ""))
	var bio_txt: String = str(_draft_profile.bio)
	_preview_bio_label.text = ("%s\n\n%s" % [bio_txt, style_note]) if not bio_txt.is_empty() else style_note


func _refresh_dossier_ui() -> void:
	_refresh_preview_only()
	for i in range(_preset_buttons.size()):
		var selected: bool = (i == _selected_preset_idx)
		_preset_buttons[i].add_theme_stylebox_override(
			"normal",
			_make_style(
				Color(0.08, 0.15, 0.22, 0.98) if selected else Color(0.04, 0.072, 0.112, 0.95),
				COLOR_GOLD if selected else COLOR_EDGE,
				6,
				10
			)
		)
	for gid in _gender_buttons:
		var sel_g: bool = (_draft_profile.gender == gid)
		(_gender_buttons[gid] as Button).add_theme_stylebox_override(
			"normal",
			_make_style(
				Color(0.08, 0.15, 0.23, 0.98) if sel_g else Color(0.04, 0.072, 0.112, 0.95),
				COLOR_CYAN if sel_g else COLOR_EDGE,
				6,
				8
			)
		)
	var active_preset_portraits: Array[String] = CommanderProfileRef.get_portraits_for_preset(_selected_preset_idx)
	if is_instance_valid(_portrait_toggle_btn):
		_portrait_toggle_btn.text = ("PRESET LOOKS (%d)" % active_preset_portraits.size()) if _show_all_portraits else ("ALL PORTRAITS (%d)" % CommanderProfileRef.PORTRAIT_IDS.size())
	if is_instance_valid(_portrait_scroll):
		_portrait_scroll.custom_minimum_size = Vector2(0.0, 240.0 if _show_all_portraits else 82.0)
	for pid in _portrait_buttons:
		var pbtn: Button = _portrait_buttons[pid] as Button
		var is_visible_btn: bool = _show_all_portraits or active_preset_portraits.has(pid) or (_draft_profile.portrait_id == pid)
		pbtn.visible = is_visible_btn
		var sel_p: bool = (_draft_profile.portrait_id == pid)
		pbtn.add_theme_stylebox_override(
			"normal",
			_make_style(
				Color(0.08, 0.16, 0.24, 0.98) if sel_p else Color(0.03, 0.055, 0.09, 0.95),
				COLOR_GOLD if sel_p else COLOR_EDGE,
				6,
				4
			)
		)
	for sid in _style_buttons:
		var sel_s: bool = (_draft_profile.command_style == sid)
		var st_acc: Color = CommanderProfileRef.COMMAND_STYLES[sid].get("accent", COLOR_CYAN)
		(_style_buttons[sid] as Button).add_theme_stylebox_override(
			"normal",
			_make_style(
				Color(0.08, 0.15, 0.22, 0.98) if sel_s else Color(0.04, 0.072, 0.112, 0.95),
				st_acc if sel_s else COLOR_EDGE,
				6,
				9
			)
		)


func _on_continue_pressed() -> void:
	var camp: Node = _get_campaign()
	if camp == null or not camp.has_saved_campaign:
		return
	var mdef: Dictionary = camp.get_mission_definition(camp.active_mission_id)
	var spath: String = str(mdef.get("scene_path", "res://scenes/bridge_ui_mockup.tscn"))
	get_tree().change_scene_to_file(spath)


func _on_sector_map_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/sector_map.tscn")


func _on_assume_command_pressed() -> void:
	var camp: Node = _get_campaign()
	if camp != null:
		camp.set_commander_profile(_draft_profile, true)
	get_tree().change_scene_to_file("res://scenes/bridge_ui_mockup.tscn")
