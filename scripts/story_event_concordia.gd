extends Control

# Post-Mission 05 Story Event: "The Concordia Hearing" (Concordia Station — USF Interstellar Assembly)
# Triggered automatically upon completing Mission 05 (Sovereign Witness) and replayable from Concordia Station.
# Plays the stitched full-motion 16:9 Council Hearing video branching on CampaignState.m05_false_flag_proven:
#   - story_concordia_evidence.ogv  (Marine-captured nav-cores prove Vaelor Hegemony responsibility)
#   - story_concordia_suspicion.ogv (USFN Herald survivor testimony & telemetry point to Vaelor)

signal event_finished

const VIDEO_EVIDENCE_PATH: String = "res://assets/video/story_concordia_evidence.ogv"
const VIDEO_SUSPICION_PATH: String = "res://assets/video/story_concordia_suspicion.ogv"

const COLOR_BG: Color = Color(0.014, 0.024, 0.044, 1.0)
const COLOR_PANEL: Color = Color(0.032, 0.056, 0.094, 0.96)
const COLOR_EDGE: Color = Color(0.22, 0.42, 0.62, 0.92)
const COLOR_TEXT: Color = Color(0.90, 0.95, 0.99)
const COLOR_MUTED: Color = Color(0.56, 0.70, 0.82)
const COLOR_USFN: Color = Color(0.96, 0.84, 0.46)
const COLOR_RANS: Color = Color(0.32, 0.86, 1.0)
const COLOR_VHN: Color = Color(0.96, 0.34, 0.32)
const COLOR_PASS: Color = Color(0.34, 0.92, 0.68)

const CUES_EVIDENCE: Array[Dictionary] = [
	{
		"t": 0.0,
		"act_title": "ACT I — USF INCIDENT REPORT (NEW GENEVA)",
		"speaker_1": "HIGH SPEAKER JULIAN MERCER",
		"speaker_2": "PRESIDING CHAIR  ·  USF INTERSTELLAR ASSEMBLY",
		"faction": "USFN",
		"vote_stage": false,
		"sub": "[SPEAKER MERCER] \"This emergency Council session is called to order. In New Geneva, unflagged raiders destroyed USFN Arbiter. Only Republic intervention allowed our investigators aboard Herald to escape.\""
	},
	{
		"t": 15.0,
		"act_title": "ACT II — ALCYONE TESTIMONY (HARD EVIDENCE)",
		"speaker_1": "AMBASSADOR ELENA ROSTOVA",
		"speaker_2": "PERMANENT REPRESENTATIVE  ·  REPUBLIC OF ALCYONE",
		"faction": "RANS",
		"vote_stage": false,
		"sub": "[AMB. ROSTOVA] \"High Speaker, this was no pirate raid. Republic Marines boarded a surrendered attacker in New Geneva. Their captured nav-cores provide indisputable proof: the Vaelor Hegemony ordered this ambush. We demand immediate sanctions.\""
	},
	{
		"t": 30.0,
		"act_title": "ACT III — VAELOR HEGEMONY RESPONSE",
		"speaker_1": "LEGATE DAMIEN KORR",
		"speaker_2": "CHIEF DELEGATE  ·  THE VAELOR HEGEMONY",
		"faction": "VHN",
		"vote_stage": false,
		"sub": "[LEGATE KORR] \"Preposterous! Vaelor had zero involvement in New Geneva. Alcyone fabricated this entire incident—staging raiders themselves—to blame us and drag the Federation into war.\""
	},
	{
		"t": 45.0,
		"act_title": "ACT IV — COUNCIL VOTE & RESOLUTION",
		"speaker_1": "HIGH SPEAKER JULIAN MERCER",
		"speaker_2": "PRESIDING CHAIR  ·  USF INTERSTELLAR ASSEMBLY",
		"faction": "USFN",
		"vote_stage": true,
		"sub": "[SPEAKER MERCER] \"The Council has voted. Fearing an open intergalactic war, sanctions against Vaelor are rejected. We recommend Alcyone and Vaelor negotiate a peace treaty.\""
	}
]

const CUES_SUSPICION: Array[Dictionary] = [
	{
		"t": 0.0,
		"act_title": "ACT I — USF INCIDENT REPORT (NEW GENEVA)",
		"speaker_1": "HIGH SPEAKER JULIAN MERCER",
		"speaker_2": "PRESIDING CHAIR  ·  USF INTERSTELLAR ASSEMBLY",
		"faction": "USFN",
		"vote_stage": false,
		"sub": "[SPEAKER MERCER] \"This emergency Council session is called to order. In New Geneva, unflagged raiders destroyed USFN Arbiter. Only Republic intervention allowed our investigators aboard Herald to escape.\""
	},
	{
		"t": 15.0,
		"act_title": "ACT II — ALCYONE TESTIMONY (STRONG SUSPICION)",
		"speaker_1": "AMBASSADOR ELENA ROSTOVA",
		"speaker_2": "PERMANENT REPRESENTATIVE  ·  REPUBLIC OF ALCYONE",
		"faction": "RANS",
		"vote_stage": false,
		"sub": "[AMB. ROSTOVA] \"High Speaker, this was no pirate raid. Survivor testimony from USFN Herald, hull profiles, and missile telemetry point to the Vaelor Hegemony. Strong suspicion demands accountability.\""
	},
	{
		"t": 29.1,
		"act_title": "ACT III — VAELOR HEGEMONY RESPONSE",
		"speaker_1": "LEGATE DAMIEN KORR",
		"speaker_2": "CHIEF DELEGATE  ·  THE VAELOR HEGEMONY",
		"faction": "VHN",
		"vote_stage": false,
		"sub": "[LEGATE KORR] \"Preposterous! Vaelor had zero involvement in New Geneva. Alcyone fabricated this entire incident—staging raiders themselves—to blame us and drag the Federation into war.\""
	},
	{
		"t": 44.2,
		"act_title": "ACT IV — COUNCIL VOTE & RESOLUTION",
		"speaker_1": "HIGH SPEAKER JULIAN MERCER",
		"speaker_2": "PRESIDING CHAIR  ·  USF INTERSTELLAR ASSEMBLY",
		"faction": "USFN",
		"vote_stage": true,
		"sub": "[SPEAKER MERCER] \"The Council has voted. Fearing an open intergalactic war, sanctions against Vaelor are rejected. We recommend Alcyone and Vaelor negotiate a peace treaty.\""
	}
]

const TOTAL_DURATION_EST: float = 60.0

var _standalone_mode: bool = true
var _evidence_branch: bool = false
var _finished: bool = false
var _muted: bool = false
var _elapsed: float = 0.0
var _active_cue_idx: int = -1

var _act_label: Label
var _branch_label: Label
var _video_player: VideoStreamPlayer
var _aspect_box: AspectRatioContainer
var _overlay: AssemblyBroadcastOverlay
var _vote_banner: PanelContainer
var _subtitle_label: Label
var _progress_bar: ProgressBar
var _mute_button: Button
var _replay_button: Button
var _continue_button: Button


class AssemblyBroadcastOverlay extends Control:
	var elapsed: float = 0.0
	var finished: bool = false
	var speaker_1: String = "HIGH SPEAKER JULIAN MERCER"
	var speaker_2: String = "PRESIDING CHAIR  ·  USF INTERSTELLAR ASSEMBLY"
	var accent_color: Color = Color(0.96, 0.84, 0.46)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		var w: float = size.x
		var h: float = size.y
		if w <= 2.0 or h <= 2.0:
			return

		# Subtle broadcast scanlines
		var y: float = 0.0
		while y < h:
			draw_line(Vector2(0.0, y), Vector2(w, y), Color(0.0, 0.06, 0.12, 0.12), 1.0)
			y += 4.0

		# Top & bottom broadcast lower-third bars
		draw_rect(Rect2(0.0, 0.0, w, 30.0), Color(0.01, 0.02, 0.04, 0.68), true)
		draw_rect(Rect2(0.0, h - 48.0, w, 48.0), Color(0.01, 0.02, 0.04, 0.78), true)

		# Corner brackets
		var bc: Color = Color(accent_color.r, accent_color.g, accent_color.b, 0.78)
		var bl: float = 16.0
		draw_line(Vector2(6, 6), Vector2(6 + bl, 6), bc, 1.8)
		draw_line(Vector2(6, 6), Vector2(6, 6 + bl), bc, 1.8)
		draw_line(Vector2(w - 6, 6), Vector2(w - 6 - bl, 6), bc, 1.8)
		draw_line(Vector2(w - 6, 6), Vector2(w - 6, 6 + bl), bc, 1.8)
		draw_line(Vector2(6, h - 6), Vector2(6 + bl, h - 6), bc, 1.8)
		draw_line(Vector2(6, h - 6), Vector2(6, h - 6 - bl), bc, 1.8)
		draw_line(Vector2(w - 6, h - 6), Vector2(w - 6 - bl, h - 6), bc, 1.8)
		draw_line(Vector2(w - 6, h - 6), Vector2(w - 6, h - 6 - bl), bc, 1.8)

		# Top-left LIVE indicator
		var blink: bool = fmod(elapsed, 1.1) < 0.65
		var dot_col: Color = Color(0.45, 0.55, 0.62) if finished else (Color(0.96, 0.28, 0.26) if blink else Color(0.42, 0.12, 0.12))
		draw_circle(Vector2(20.0, 15.0), 4.2, dot_col)
		var tag_txt: String = "SESSION ADJOURNED  ·  CONCORDIA ARCHIVE" if finished else "LIVE PUBLIC RELAY  ·  CONCORDIA INTERSTELLAR ASSEMBLY"
		draw_string(font, Vector2(30.0, 19.0), tag_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.80, 0.90, 0.98))

		# Top-right channel tag
		draw_string(font, Vector2(w - 208.0, 19.0), "USF-NET // EMERGENCY HEARING", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.96, 0.84, 0.46, 0.92))

		# Bottom-left faction accent bar + speaker nameplate
		draw_rect(Rect2(14.0, h - 40.0, 4.0, 30.0), accent_color, true)
		draw_string(font, Vector2(26.0, h - 25.0), speaker_1, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, accent_color)
		draw_string(font, Vector2(26.0, h - 11.0), speaker_2, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.74, 0.86, 0.94))


func set_standalone_mode(enabled: bool) -> void:
	_standalone_mode = enabled


func set_evidence_branch(proven: bool) -> void:
	_evidence_branch = proven


func get_active_video_path() -> String:
	return VIDEO_EVIDENCE_PATH if _evidence_branch else VIDEO_SUSPICION_PATH


func get_active_cues() -> Array[Dictionary]:
	return CUES_EVIDENCE if _evidence_branch else CUES_SUSPICION


func _get_campaign() -> Node:
	return get_node_or_null("/root/CampaignState") if is_inside_tree() else null


func _ready() -> void:
	var camp: Node = _get_campaign()
	if camp != null:
		_evidence_branch = bool(camp.get("m05_false_flag_proven"))
	_build_ui()
	_start_playback()


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = COLOR_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 12)
	margin.add_child(root_vbox)

	# --- Header Bar ---
	var header_panel: PanelContainer = PanelContainer.new()
	header_panel.add_theme_stylebox_override("panel", _make_style(COLOR_PANEL, COLOR_EDGE, 6, 10))
	root_vbox.add_child(header_panel)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	header_panel.add_child(hbox)

	var title_vbox: VBoxContainer = VBoxContainer.new()
	title_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vbox.add_theme_constant_override("separation", 2)
	hbox.add_child(title_vbox)

	var top_title: Label = _make_label("UNITED STAR FEDERATION COUNCIL  —  EMERGENCY HEARING ON NEW GENEVA", 14, COLOR_USFN)
	title_vbox.add_child(top_title)

	var sub_row: HBoxContainer = HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 16)
	title_vbox.add_child(sub_row)

	_act_label = _make_label("ACT I — USF INCIDENT REPORT (NEW GENEVA)", 11, COLOR_TEXT)
	sub_row.add_child(_act_label)

	var branch_txt: String = (
		"DOSSIER: HARD EVIDENCE (CAPTURED NAV-CORES)" if _evidence_branch
		else "DOSSIER: SURVIVOR TESTIMONY (STRONG SUSPICION)"
	)
	_branch_label = _make_label(branch_txt, 10, COLOR_RANS if _evidence_branch else COLOR_MUTED)
	sub_row.add_child(_branch_label)

	_mute_button = _make_button("AUDIO: ON", COLOR_RANS)
	_mute_button.pressed.connect(_on_toggle_mute)
	hbox.add_child(_mute_button)

	var skip_btn: Button = _make_button("SKIP TO SECTOR MAP", COLOR_MUTED)
	skip_btn.pressed.connect(_on_continue_pressed)
	hbox.add_child(skip_btn)

	# --- Center 16:9 Broadcast Feed ---
	var video_frame: PanelContainer = PanelContainer.new()
	video_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	video_frame.add_theme_stylebox_override("panel", _make_style(Color(0.008, 0.014, 0.024, 1.0), COLOR_EDGE, 6, 6))
	root_vbox.add_child(video_frame)

	_aspect_box = AspectRatioContainer.new()
	_aspect_box.ratio = 16.0 / 9.0
	_aspect_box.stretch_mode = AspectRatioContainer.STRETCH_FIT
	_aspect_box.alignment_horizontal = AspectRatioContainer.ALIGNMENT_CENTER
	_aspect_box.alignment_vertical = AspectRatioContainer.ALIGNMENT_CENTER
	_aspect_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aspect_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	video_frame.add_child(_aspect_box)

	var feed_holder: Control = Control.new()
	feed_holder.clip_contents = true
	feed_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feed_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_aspect_box.add_child(feed_holder)

	_video_player = VideoStreamPlayer.new()
	_video_player.expand = true
	_video_player.set_anchors_preset(Control.PRESET_FULL_RECT)
	_video_player.finished.connect(_on_video_finished)
	feed_holder.add_child(_video_player)

	_overlay = AssemblyBroadcastOverlay.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	feed_holder.add_child(_overlay)

	# --- Act IV Council Vote Resolution Banner (shown during Act IV) ---
	_vote_banner = PanelContainer.new()
	_vote_banner.visible = false
	_vote_banner.add_theme_stylebox_override("panel", _make_style(Color(0.04, 0.06, 0.10, 0.96), COLOR_USFN, 6, 10))
	root_vbox.add_child(_vote_banner)

	var vote_hbox: HBoxContainer = HBoxContainer.new()
	vote_hbox.add_theme_constant_override("separation", 24)
	_vote_banner.add_child(vote_hbox)

	var v_left: Label = _make_label("MOTION 44-B (SANCTIONS AGAINST VAELOR HEGEMONY):  REJECTED  [FEAR OF INTERGALACTIC WAR]", 11, COLOR_VHN)
	v_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vote_hbox.add_child(v_left)

	var v_right: Label = _make_label("RESOLUTION 44-C:  RECOMMENDATION FOR ALCYONE–VAELOR PEACE TREATY  [ADOPTED]", 11, COLOR_PASS)
	v_right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vote_hbox.add_child(v_right)

	# --- Bottom Subtitle & Controls Panel ---
	var footer_panel: PanelContainer = PanelContainer.new()
	footer_panel.add_theme_stylebox_override("panel", _make_style(COLOR_PANEL, COLOR_EDGE, 6, 12))
	root_vbox.add_child(footer_panel)

	var f_vbox: VBoxContainer = VBoxContainer.new()
	f_vbox.add_theme_constant_override("separation", 8)
	footer_panel.add_child(f_vbox)

	_subtitle_label = _make_label("", 13, COLOR_TEXT, true)
	_subtitle_label.custom_minimum_size.y = 42.0
	f_vbox.add_child(_subtitle_label)

	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = TOTAL_DURATION_EST
	_progress_bar.value = 0.0
	_progress_bar.show_percentage = false
	_progress_bar.custom_minimum_size.y = 6.0
	var bg_sb: StyleBoxFlat = StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.06, 0.10, 0.16)
	bg_sb.set_corner_radius_all(3)
	var fill_sb: StyleBoxFlat = StyleBoxFlat.new()
	fill_sb.bg_color = COLOR_USFN
	fill_sb.set_corner_radius_all(3)
	_progress_bar.add_theme_stylebox_override("background", bg_sb)
	_progress_bar.add_theme_stylebox_override("fill", fill_sb)
	f_vbox.add_child(_progress_bar)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	f_vbox.add_child(btn_row)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_row.add_child(spacer)

	_replay_button = _make_button("REPLAY HEARING", COLOR_RANS)
	_replay_button.pressed.connect(_on_replay_pressed)
	btn_row.add_child(_replay_button)

	_continue_button = _make_button("CONTINUE TO SECTOR MAP  →", COLOR_USFN)
	_continue_button.pressed.connect(_on_continue_pressed)
	btn_row.add_child(_continue_button)


func _start_playback() -> void:
	_finished = false
	_elapsed = 0.0
	_active_cue_idx = -1
	if _vote_banner != null:
		_vote_banner.visible = false
	if _overlay != null:
		_overlay.finished = false
		_overlay.elapsed = 0.0

	var vpath: String = get_active_video_path()
	if is_inside_tree() and ResourceLoader.exists(vpath):
		var stream: VideoStream = load(vpath) as VideoStream
		if stream != null and _video_player != null:
			_video_player.stream = stream
			_video_player.volume_db = -80.0 if _muted else 0.0
			_video_player.play()
	_sync_cue(0.0)


func _process(delta: float) -> void:
	if _finished:
		return
	var t: float = _elapsed
	if _video_player != null and _video_player.is_playing():
		t = _video_player.stream_position
		var vtex: Texture2D = _video_player.get_video_texture()
		if vtex != null and _aspect_box != null:
			var vs: Vector2 = vtex.get_size()
			if vs.x > 1.0 and vs.y > 1.0:
				_aspect_box.ratio = vs.x / vs.y
	else:
		_elapsed += delta
		t = _elapsed
	_elapsed = maxf(_elapsed, t)
	if _progress_bar != null:
		_progress_bar.value = clampf(t, 0.0, _progress_bar.max_value)
	if _overlay != null:
		_overlay.elapsed = t
		_overlay.queue_redraw()
	_sync_cue(t)


func _sync_cue(t: float) -> void:
	var cues: Array[Dictionary] = get_active_cues()
	var idx: int = 0
	for i in range(cues.size()):
		if t >= float(cues[i].get("t", 0.0)):
			idx = i
	if idx == _active_cue_idx:
		return
	_active_cue_idx = idx
	var cue: Dictionary = cues[idx]
	var fac: String = str(cue.get("faction", "USFN"))
	var col: Color = COLOR_USFN
	if fac == "RANS":
		col = COLOR_RANS
	elif fac == "VHN":
		col = COLOR_VHN
	if _act_label != null:
		_act_label.text = str(cue.get("act_title", ""))
		_act_label.add_theme_color_override("font_color", col)
	if _subtitle_label != null:
		_subtitle_label.text = str(cue.get("sub", ""))
	if _overlay != null:
		_overlay.speaker_1 = str(cue.get("speaker_1", ""))
		_overlay.speaker_2 = str(cue.get("speaker_2", ""))
		_overlay.accent_color = col
		_overlay.queue_redraw()
	if _vote_banner != null:
		_vote_banner.visible = bool(cue.get("vote_stage", false))


func _on_video_finished() -> void:
	_finished = true
	if _overlay != null:
		_overlay.finished = true
		_overlay.queue_redraw()
	if _progress_bar != null:
		_progress_bar.value = _progress_bar.max_value
	if _vote_banner != null:
		_vote_banner.visible = true
	var camp: Node = _get_campaign()
	if camp != null and camp.has_method("mark_concordia_event_seen"):
		camp.mark_concordia_event_seen()
	event_finished.emit()


func _on_toggle_mute() -> void:
	_muted = not _muted
	if _video_player != null:
		_video_player.volume_db = -80.0 if _muted else 0.0
	if _mute_button != null:
		_mute_button.text = "AUDIO: MUTE" if _muted else "AUDIO: ON"


func _on_replay_pressed() -> void:
	_start_playback()


func _on_continue_pressed() -> void:
	if _video_player != null:
		_video_player.stop()
	_finished = true
	var camp: Node = _get_campaign()
	if camp != null and camp.has_method("mark_concordia_event_seen"):
		camp.mark_concordia_event_seen()
	event_finished.emit()
	if _standalone_mode and is_inside_tree():
		get_tree().change_scene_to_file("res://scenes/sector_map.tscn")


func _make_label(text: String, font_size: int, color: Color, autowrap: bool = false) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	if autowrap:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return lbl


func _make_style(bg: Color, border: Color, radius: int, pad: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	return sb


func _make_button(label_text: String, accent: Color) -> Button:
	var btn: Button = Button.new()
	btn.text = label_text
	btn.add_theme_font_size_override("font_size", 11)
	btn.add_theme_color_override("font_color", COLOR_TEXT)
	btn.add_theme_stylebox_override("normal", _make_style(Color(accent.r * 0.16, accent.g * 0.16, accent.b * 0.16, 0.95), accent, 5, 8))
	btn.add_theme_stylebox_override("hover", _make_style(Color(accent.r * 0.28, accent.g * 0.28, accent.b * 0.28, 0.98), accent, 5, 8))
	btn.add_theme_stylebox_override("pressed", _make_style(Color(accent.r * 0.36, accent.g * 0.36, accent.b * 0.36, 1.0), accent, 5, 8))
	return btn
