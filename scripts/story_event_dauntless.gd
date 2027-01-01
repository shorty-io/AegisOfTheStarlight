extends Control

# Post-Mission 08 Story Event: "Commissioning of RANS Dauntless" (Highgate Fleet Yards — Alcyone)
# Triggered automatically upon completing Mission 08 (The Defense of New Geneva) and replayable from Alcyone.
# Live 3D Highgate Fleet Yards showcase featuring the newly built battlecruiser RANS Dauntless (BC-22)
# and Dr. Henrik Lindqvist's reveal of the RANS-EW Mirage ghost-replication decoy missile.

signal event_finished

const ShipMeshBuilder = preload("res://scripts/ship_mesh_builder.gd")

const COLOR_BG: Color = Color(0.012, 0.022, 0.042, 1.0)
const COLOR_PANEL: Color = Color(0.028, 0.052, 0.092, 0.94)
const COLOR_EDGE: Color = Color(0.24, 0.50, 0.74, 0.92)
const COLOR_TEXT: Color = Color(0.92, 0.96, 1.0)
const COLOR_MUTED: Color = Color(0.58, 0.72, 0.85)
const COLOR_CYAN: Color = Color(0.30, 0.88, 1.0)
const COLOR_MIRAGE: Color = Color(0.64, 0.52, 1.0)
const COLOR_GOLD: Color = Color(0.98, 0.82, 0.36)
const COLOR_GREEN: Color = Color(0.34, 0.94, 0.68)

const TOTAL_DURATION: float = 96.0
const ACT_I_END: float = 22.5
const ACT_II_END: float = 47.0
const ACT_IIIA_END: float = 66.5
const ACT_IIIB_END: float = 80.5

const SKY_SHADER_CODE: String = """
shader_type sky;

void sky() {
	vec3 d = normalize(EYEDIR);
	float band = exp(-abs(d.y) * 3.2);
	float swirl = sin(d.x * 4.5 + d.z * 3.2) * cos(d.z * 5.1 - d.y * 4.0);
	vec3 deep = vec3(0.008, 0.014, 0.032);
	vec3 neb1 = vec3(0.03, 0.08, 0.16) * band * (0.5 + 0.5 * swirl);
	vec3 neb2 = vec3(0.08, 0.05, 0.15) * pow(max(0.0, d.x * 0.6 + 0.4), 2.5) * band;
	vec3 cell = floor(d * 240.0);
	float h = fract(sin(dot(cell, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	float star = step(0.9965, h) * (0.65 + 0.35 * sin(h * 120.0));
	COLOR = deep + neb1 + neb2 + vec3(0.82, 0.90, 1.0) * star;
}
"""

var _cues: Array[Dictionary] = []
var _elapsed: float = 0.0
var _paused: bool = false
var _muted: bool = false
var _finished: bool = false
var _active_cue_idx: int = -1
var _commander_name: String = "Elena Vasquez"
var _prev_rank: String = "Captain"
var _mouth_timer: float = 0.0
var _voice_env: float = 0.0
var _cur_mouth_frame: int = 0
var _mouth_hold_timer: float = 0.0
var _blink_cooldown: float = 3.8
var _blink_remaining: float = 0.0
var _eq_bars: Array[ColorRect] = []
var _voice_player: AudioStreamPlayer
var _voice_streams: Dictionary = {}

# UI nodes
var _act_label: Label
var _status_label: Label
var _speaker_portrait: TextureRect
var _speaker_portrait_overlay: TextureRect
var _portrait_crossfade: float = 1.0
var _speaker_name_label: Label
var _speaker_role_label: Label
var _subtitle_label: Label
var _progress_bar: ProgressBar
var _pause_btn: Button
var _mute_btn: Button
var _act_buttons: Array[Button] = []

# Floating contextual dossier card
var _dossier_title: Label
var _dossier_badge: Label
var _dossier_body: VBoxContainer

# 3D Showcase nodes
var _viewport: SubViewport
var _camera: Camera3D
var _dauntless_rig: Node3D
var _dauntless_plumes: Array = []
var _mirage_rig: Node3D
var _mirage_ghost_ring: Node3D
var _ghost_nodes: Array[Node3D] = []
var _salvo_container: Node3D
var _salvo_birds: Array[Dictionary] = []
var _salvo_spawned: bool = false

var _portrait_textures: Dictionary = {}


func _ready() -> void:
	_load_commander_context()
	_build_cues()
	_preload_portraits()
	_setup_voice_audio()
	_build_ui()
	_build_3d_stage()
	_apply_cue(0)


func _setup_voice_audio() -> void:
	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = "CIC_VOX" if AudioServer.get_bus_index("CIC_VOX") >= 0 else "Master"
	_voice_player.volume_db = 0.0
	add_child(_voice_player)
	for i in range(1, 6):
		var vid: String = "dauntless_%02d" % i
		var res_p: String = "res://assets/audio/voices/%s.mp3" % vid
		var stream: AudioStream = null
		if ResourceLoader.exists(res_p):
			stream = ResourceLoader.load(res_p) as AudioStream
		if stream == null:
			var abs_p: String = ProjectSettings.globalize_path(res_p)
			if FileAccess.file_exists(abs_p):
				var bytes: PackedByteArray = FileAccess.get_file_as_bytes(abs_p)
				if not bytes.is_empty():
					var mp3: AudioStreamMP3 = AudioStreamMP3.new()
					mp3.data = bytes
					stream = mp3
		if stream != null:
			_voice_streams[vid] = stream


func _load_commander_context() -> void:
	var camp: Node = get_node_or_null("/root/CampaignState")
	if camp != null and camp.has_method("get_commander"):
		var prof = camp.get_commander()
		if prof != null:
			_commander_name = str(prof.get("commander_name"))
			_prev_rank = str(prof.get("rank"))
			if _commander_name.is_empty():
				_commander_name = "Elena Vasquez"


func _build_cues() -> void:
	_cues = [
		{
			"t": 0.0,
			"act": 1,
			"voice_id": "dauntless_01",
			"act_title": "ACT I — HIGHGATE COMMENDATION & PROMOTION",
			"speaker_key": "vance",
			"speaker_name": "FLEET ADMIRAL ALISTAIR VANCE",
			"speaker_role": "CINC REPUBLIC HOME FLEET  ·  HIGHGATE COMMAND (ALCYONE)",
			"accent": COLOR_GOLD,
			"sub": "[ADM. VANCE] \"Captain... no, Commodore. After Vespera burned, half the House of Commons thought we were finished. Yet you held New Geneva, shattered Vaelor's encirclement, and saved our lifeline. High Command has approved your immediate promotion—and the keys to our newest hull.\""
		},
		{
			"t": ACT_I_END,
			"act": 2,
			"voice_id": "dauntless_02",
			"act_title": "ACT II — FAST BATTLECRUISER RANS DAUNTLESS (BC-22)",
			"speaker_key": "vance",
			"speaker_name": "FLEET ADMIRAL ALISTAIR VANCE",
			"speaker_role": "CINC REPUBLIC HOME FLEET  ·  HIGHGATE SLIPWAY 01",
			"accent": COLOR_CYAN,
			"sub": "[ADM. VANCE] \"Behold... RANS Dauntless. Lead ship of a brand-new fast battlecruiser class. Twelve triple-tiered broadside missile tubes—double Warspite's throw weight—and oversized quad drives pushing 480 G. She outruns cruisers, and hits like a wall of battle.\""
		},
		{
			"t": ACT_II_END,
			"act": 3,
			"voice_id": "dauntless_03",
			"act_title": "ACT III — PROJECT MIRAGE (EW PENETRATION-AID MISSILE)",
			"speaker_key": "lindqvist",
			"speaker_name": "DR. HENRIK LINDQVIST",
			"speaker_role": "CHIEF ORDNANCE SCIENTIST  ·  ALCYONE BUWEAPS R&D",
			"accent": COLOR_MIRAGE,
			"sub": "[DR. LINDQVIST] \"Commodore! After Vespera fell, my team worked round the clock without sleep to give you an edge. This is Project Mirage—our new Electronic Warfare decoy missile. Every single Mirage bird projects four convincing strike-missile signatures across enemy radar and gravitic arrays.\""
		},
		{
			"t": ACT_IIIA_END,
			"act": 3,
			"voice_id": "dauntless_04",
			"act_title": "ACT III — MIXED-SALVO SATURATION TRIAL",
			"speaker_key": "lindqvist",
			"speaker_name": "DR. HENRIK LINDQVIST",
			"speaker_role": "CHIEF ORDNANCE SCIENTIST  ·  ALCYONE BUWEAPS R&D",
			"accent": COLOR_MIRAGE,
			"sub": "[DR. LINDQVIST] \"Mix Mirage decoys directly into your Glaive broadsides. Vaelor counter-missiles and point-defense railguns will tear themselves apart chasing phantom echoes—while your real warheads punch straight through their sidewalls!\""
		},
		{
			"t": ACT_IIIB_END,
			"act": 4,
			"voice_id": "dauntless_05",
			"act_title": "ACT IV — COMMAND PENNANT TRANSFERRED (ACT III READY)",
			"speaker_key": "vance",
			"speaker_name": "FLEET ADMIRAL ALISTAIR VANCE",
			"speaker_role": "CINC REPUBLIC HOME FLEET  ·  HIGHGATE COMMAND (ALCYONE)",
			"accent": COLOR_GREEN,
			"sub": "[ADM. VANCE] \"Dauntless and Mirage are now cleared in your Naval Intelligence Registry. We have bled enough in this war, Commodore. Take your new flagship out of Highgate... and push the Hegemony back.\""
		}
	]


func _preload_portraits() -> void:
	var paths: Dictionary = {
		"vance_0": "res://assets/portraits/admiral_vance.jpg",
		"vance_1": "res://assets/portraits/admiral_vance_mid.jpg",
		"vance_2": "res://assets/portraits/admiral_vance_open.jpg",
		"vance_blink": "res://assets/portraits/admiral_vance_blink.jpg",
		"lindqvist_0": "res://assets/portraits/dr_lindqvist.jpg",
		"lindqvist_1": "res://assets/portraits/dr_lindqvist_mid.jpg",
		"lindqvist_2": "res://assets/portraits/dr_lindqvist_open.jpg"
	}
	for k in paths:
		var p: String = str(paths[k])
		if ResourceLoader.exists(p):
			_portrait_textures[k] = ResourceLoader.load(p)
		elif FileAccess.file_exists(ProjectSettings.globalize_path(p)):
			var img: Image = Image.new()
			if img.load(ProjectSettings.globalize_path(p)) == OK:
				_portrait_textures[k] = ImageTexture.create_from_image(img)


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = COLOR_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override("separation", 0)
	add_child(root_vbox)

	# 1. Top Header Bar
	var hdr_panel: PanelContainer = PanelContainer.new()
	hdr_panel.custom_minimum_size = Vector2(0, 62)
	var hdr_style: StyleBoxFlat = StyleBoxFlat.new()
	hdr_style.bg_color = COLOR_PANEL
	hdr_style.border_color = COLOR_EDGE
	hdr_style.border_width_bottom = 2
	hdr_style.content_margin_left = 20
	hdr_style.content_margin_right = 20
	hdr_style.content_margin_top = 8
	hdr_style.content_margin_bottom = 8
	hdr_panel.add_theme_stylebox_override("panel", hdr_style)
	root_vbox.add_child(hdr_panel)

	var hdr_hbox: HBoxContainer = HBoxContainer.new()
	hdr_hbox.add_theme_constant_override("separation", 12)
	hdr_panel.add_child(hdr_hbox)

	var title_col: VBoxContainer = VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 2)
	hdr_hbox.add_child(title_col)

	var k_lbl: Label = Label.new()
	k_lbl.text = "REPUBLIC OF ALCYONE  ·  HIGHGATE FLEET YARDS  ·  ACT III COMMISSIONING"
	k_lbl.add_theme_font_size_override("font_size", 11)
	k_lbl.add_theme_color_override("font_color", COLOR_GOLD)
	title_col.add_child(k_lbl)

	_act_label = Label.new()
	_act_label.text = "ACT I — HIGHGATE COMMENDATION & PROMOTION"
	_act_label.add_theme_font_size_override("font_size", 18)
	_act_label.add_theme_color_override("font_color", COLOR_TEXT)
	title_col.add_child(_act_label)

	var act_times: Array[float] = [0.0, ACT_I_END, ACT_II_END, ACT_IIIB_END]
	var act_names: Array[String] = ["ACT I", "ACT II", "ACT III", "ACT IV"]
	for i in range(4):
		var ab: Button = _make_button(act_names[i], COLOR_EDGE)
		var jump_t: float = act_times[i]
		ab.pressed.connect(func(): _jump_to_time(jump_t))
		hdr_hbox.add_child(ab)
		_act_buttons.append(ab)

	_pause_btn = _make_button("PAUSE", COLOR_CYAN)
	_pause_btn.pressed.connect(_toggle_pause)
	hdr_hbox.add_child(_pause_btn)

	_mute_btn = _make_button("AUDIO: ON", COLOR_CYAN)
	_mute_btn.pressed.connect(_toggle_mute)
	hdr_hbox.add_child(_mute_btn)

	var replay_btn: Button = _make_button("REPLAY", COLOR_MUTED)
	replay_btn.pressed.connect(_restart_playback)
	hdr_hbox.add_child(replay_btn)

	var cont_btn: Button = _make_button("CONTINUE TO SECTOR MAP", COLOR_GREEN)
	cont_btn.pressed.connect(_complete_event)
	hdr_hbox.add_child(cont_btn)

	# 2. Main 3D Showcase Area + Floating Dossier Overlay
	var stage_host: Control = Control.new()
	stage_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(stage_host)

	var vp_container: SubViewportContainer = SubViewportContainer.new()
	vp_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	vp_container.stretch = true
	stage_host.add_child(vp_container)

	_viewport = SubViewport.new()
	_viewport.size = Vector2i(1280, 680)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.msaa_3d = Viewport.MSAA_4X
	vp_container.add_child(_viewport)

	# Top-left live optical feed stamp
	_status_label = Label.new()
	_status_label.text = "OPTICAL RECON FEED  ·  HIGHGATE SLIPWAY 01  ·  RANS DAUNTLESS (BC-22)"
	_status_label.position = Vector2(22, 16)
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.add_theme_color_override("font_color", COLOR_CYAN)
	stage_host.add_child(_status_label)

	# Floating right-side tactical dossier panel
	var dossier_panel: PanelContainer = PanelContainer.new()
	dossier_panel.anchor_left = 1.0
	dossier_panel.anchor_right = 1.0
	dossier_panel.anchor_top = 0.0
	dossier_panel.anchor_bottom = 0.0
	dossier_panel.offset_left = -410
	dossier_panel.offset_right = -20
	dossier_panel.offset_top = 18
	dossier_panel.offset_bottom = 350
	var d_style: StyleBoxFlat = StyleBoxFlat.new()
	d_style.bg_color = Color(0.020, 0.038, 0.070, 0.88)
	d_style.border_color = COLOR_EDGE
	d_style.set_border_width_all(1)
	d_style.set_corner_radius_all(6)
	d_style.set_content_margin_all(14)
	dossier_panel.add_theme_stylebox_override("panel", d_style)
	stage_host.add_child(dossier_panel)

	var d_vbox: VBoxContainer = VBoxContainer.new()
	d_vbox.add_theme_constant_override("separation", 8)
	dossier_panel.add_child(d_vbox)

	_dossier_badge = Label.new()
	_dossier_badge.add_theme_font_size_override("font_size", 10)
	_dossier_badge.add_theme_color_override("font_color", COLOR_GOLD)
	d_vbox.add_child(_dossier_badge)

	_dossier_title = Label.new()
	_dossier_title.add_theme_font_size_override("font_size", 16)
	_dossier_title.add_theme_color_override("font_color", COLOR_TEXT)
	d_vbox.add_child(_dossier_title)

	var sep: HSeparator = HSeparator.new()
	d_vbox.add_child(sep)

	_dossier_body = VBoxContainer.new()
	_dossier_body.add_theme_constant_override("separation", 6)
	d_vbox.add_child(_dossier_body)

	# 3. Bottom Speaker & Subtitle Bar
	var btm_panel: PanelContainer = PanelContainer.new()
	btm_panel.custom_minimum_size = Vector2(0, 168)
	var btm_style: StyleBoxFlat = StyleBoxFlat.new()
	btm_style.bg_color = COLOR_PANEL
	btm_style.border_color = COLOR_EDGE
	btm_style.border_width_top = 2
	btm_style.content_margin_left = 22
	btm_style.content_margin_right = 22
	btm_style.content_margin_top = 12
	btm_style.content_margin_bottom = 12
	btm_panel.add_theme_stylebox_override("panel", btm_style)
	root_vbox.add_child(btm_panel)

	var btm_vbox: VBoxContainer = VBoxContainer.new()
	btm_vbox.add_theme_constant_override("separation", 8)
	btm_panel.add_child(btm_vbox)

	var speaker_row: HBoxContainer = HBoxContainer.new()
	speaker_row.add_theme_constant_override("separation", 18)
	btm_vbox.add_child(speaker_row)

	var portrait_frame: PanelContainer = PanelContainer.new()
	portrait_frame.custom_minimum_size = Vector2(116, 116)
	portrait_frame.clip_contents = true
	var pf_style: StyleBoxFlat = StyleBoxFlat.new()
	pf_style.bg_color = Color(0.015, 0.025, 0.045, 1.0)
	pf_style.border_color = COLOR_CYAN
	pf_style.set_border_width_all(2)
	portrait_frame.add_theme_stylebox_override("panel", pf_style)
	speaker_row.add_child(portrait_frame)

	var portrait_clip: Control = Control.new()
	portrait_clip.clip_contents = true
	portrait_clip.set_anchors_preset(Control.PRESET_FULL_RECT)
	portrait_frame.add_child(portrait_clip)

	_speaker_portrait = TextureRect.new()
	_speaker_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_speaker_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_speaker_portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
	_speaker_portrait.pivot_offset = Vector2(56, 56)
	portrait_clip.add_child(_speaker_portrait)

	_speaker_portrait_overlay = TextureRect.new()
	_speaker_portrait_overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_speaker_portrait_overlay.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_speaker_portrait_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_speaker_portrait_overlay.pivot_offset = Vector2(56, 56)
	_speaker_portrait_overlay.modulate = Color(1.0, 1.0, 1.0, 0.0)
	portrait_clip.add_child(_speaker_portrait_overlay)

	# Subtle live subspace voice equalizer along bottom edge of portrait
	var eq_bg: ColorRect = ColorRect.new()
	eq_bg.color = Color(0.01, 0.03, 0.06, 0.65)
	eq_bg.anchor_left = 0.0
	eq_bg.anchor_right = 1.0
	eq_bg.anchor_top = 1.0
	eq_bg.anchor_bottom = 1.0
	eq_bg.offset_top = -16
	eq_bg.offset_bottom = 0
	portrait_clip.add_child(eq_bg)

	var eq_row: HBoxContainer = HBoxContainer.new()
	eq_row.anchor_left = 0.0
	eq_row.anchor_right = 1.0
	eq_row.anchor_top = 1.0
	eq_row.anchor_bottom = 1.0
	eq_row.offset_left = 6
	eq_row.offset_right = -6
	eq_row.offset_top = -14
	eq_row.offset_bottom = -2
	eq_row.alignment = BoxContainer.ALIGNMENT_CENTER
	eq_row.add_theme_constant_override("separation", 3)
	portrait_clip.add_child(eq_row)
	for _bi in range(12):
		var bar_host: Control = Control.new()
		bar_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
		eq_row.add_child(bar_host)
		var bar: ColorRect = ColorRect.new()
		bar.color = COLOR_CYAN
		bar.anchor_left = 0.0
		bar.anchor_right = 1.0
		bar.anchor_top = 1.0
		bar.anchor_bottom = 1.0
		bar.offset_top = -2
		bar.offset_bottom = 0
		bar_host.add_child(bar)
		_eq_bars.append(bar)

	var text_col: VBoxContainer = VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 4)
	speaker_row.add_child(text_col)

	_speaker_name_label = Label.new()
	_speaker_name_label.add_theme_font_size_override("font_size", 15)
	_speaker_name_label.add_theme_color_override("font_color", COLOR_GOLD)
	text_col.add_child(_speaker_name_label)

	_speaker_role_label = Label.new()
	_speaker_role_label.add_theme_font_size_override("font_size", 11)
	_speaker_role_label.add_theme_color_override("font_color", COLOR_MUTED)
	text_col.add_child(_speaker_role_label)

	_subtitle_label = Label.new()
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.add_theme_font_size_override("font_size", 15)
	_subtitle_label.add_theme_color_override("font_color", COLOR_TEXT)
	text_col.add_child(_subtitle_label)

	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = TOTAL_DURATION
	_progress_bar.show_percentage = false
	_progress_bar.custom_minimum_size = Vector2(0, 8)
	btm_vbox.add_child(_progress_bar)


func _build_3d_stage() -> void:
	var world_root: Node3D = Node3D.new()
	_viewport.add_child(world_root)

	# Environment & Deep-Space Nebula Sky
	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	var sky: Sky = Sky.new()
	var sky_mat: ShaderMaterial = ShaderMaterial.new()
	var sky_shader: Shader = Shader.new()
	sky_shader.code = SKY_SHADER_CODE
	sky_mat.shader = sky_shader
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.28, 0.36, 0.48)
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.glow_bloom = 0.22
	env_node.environment = env
	world_root.add_child(env_node)

	# Key + Cool Rim Lighting
	var key_light: DirectionalLight3D = DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-28.0, 42.0, 0.0)
	key_light.light_color = Color(1.0, 0.96, 0.90)
	key_light.light_energy = 2.4
	world_root.add_child(key_light)

	var rim_light: DirectionalLight3D = DirectionalLight3D.new()
	rim_light.rotation_degrees = Vector3(18.0, -135.0, 0.0)
	rim_light.light_color = Color(0.32, 0.72, 1.0)
	rim_light.light_energy = 1.35
	world_root.add_child(rim_light)

	# Camera
	_camera = Camera3D.new()
	_camera.fov = 42.0
	_camera.near = 0.1
	_camera.far = 400.0
	world_root.add_child(_camera)

	# 1. RANS Dauntless (BC-22) Hero Rig
	_dauntless_rig = Node3D.new()
	world_root.add_child(_dauntless_rig)
	var built_ship: Dictionary = ShipMeshBuilder.build_republic_dauntless("BC-22")
	var ship_root: Node3D = built_ship.get("root", null)
	if ship_root != null:
		_dauntless_rig.add_child(ship_root)
	_dauntless_plumes = built_ship.get("plumes", [])

	# 2. RANS-EW Mirage Hero Inspection Rig (isolated offset stage for Act III)
	_mirage_rig = Node3D.new()
	_mirage_rig.position = Vector3(0.0, 0.0, 120.0)
	world_root.add_child(_mirage_rig)
	var mirage_hero: Node3D = ShipMeshBuilder.build_3d_missile("REPUBLIC_MIRAGE")
	if mirage_hero != null:
		mirage_hero.scale = Vector3(3.2, 3.2, 3.2)
		_mirage_rig.add_child(mirage_hero)

	# 4 Holographic Ghost Echoes orbiting Mirage to illustrate 4x signature spoofing
	_mirage_ghost_ring = Node3D.new()
	_mirage_rig.add_child(_mirage_ghost_ring)
	var ghost_mat: StandardMaterial3D = StandardMaterial3D.new()
	ghost_mat.albedo_color = Color(0.45, 0.72, 1.0, 0.34)
	ghost_mat.emission_enabled = true
	ghost_mat.emission = Color(0.55, 0.45, 1.0)
	ghost_mat.emission_energy_multiplier = 2.6
	ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for gi in range(4):
		var g_holder: Node3D = Node3D.new()
		var g_cone: MeshInstance3D = MeshInstance3D.new()
		var cm: CylinderMesh = CylinderMesh.new()
		cm.top_radius = 0.04
		cm.bottom_radius = 0.28
		cm.height = 2.8
		cm.material = ghost_mat
		g_cone.mesh = cm
		g_cone.rotation_degrees = Vector3(0.0, 0.0, -90.0)
		g_holder.add_child(g_cone)
		_mirage_ghost_ring.add_child(g_holder)
		_ghost_nodes.append(g_holder)

	# 3. Live Mixed-Salvo Launch Container (Act III second half)
	_salvo_container = Node3D.new()
	world_root.add_child(_salvo_container)


func _spawn_mixed_salvo_demo() -> void:
	_clear_salvo_demo()
	_salvo_spawned = true
	for i in range(12):
		var is_ew: bool = (i % 3 == 0)
		var variant: String = "REPUBLIC_MIRAGE" if is_ew else "REPUBLIC_GLAIVE"
		var m_node: Node3D = ShipMeshBuilder.build_3d_missile(variant)
		if m_node == null:
			continue
		var side_sign: float = -1.0 if (i % 2 == 0) else 1.0
		var row: int = (i / 2) % 3
		var start_pos: Vector3 = Vector3(
			2.5 - float(i) * 0.65,
			-0.8 + float(row) * 0.7,
			side_sign * 4.2
		)
		m_node.position = start_pos
		_salvo_container.add_child(m_node)
		_salvo_birds.append({
			"node": m_node,
			"is_ew": is_ew,
			"start": start_pos,
			"vel": Vector3(16.0, float(row - 1) * 1.1, side_sign * (3.8 + float(i % 4) * 0.9)),
			"age": -float(i) * 0.14
		})


func _clear_salvo_demo() -> void:
	for b in _salvo_birds:
		var n: Node3D = b.get("node", null)
		if n != null and is_instance_valid(n):
			n.queue_free()
	_salvo_birds.clear()
	_salvo_spawned = false


func _process(delta: float) -> void:
	if _paused or _finished:
		return
	_elapsed += delta
	_mouth_timer += delta
	if _progress_bar != null:
		_progress_bar.value = clampf(_elapsed, 0.0, TOTAL_DURATION)

	# Determine active cue
	var target_idx: int = 0
	for i in range(_cues.size()):
		if _elapsed >= float(_cues[i]["t"]):
			target_idx = i
	if target_idx != _active_cue_idx:
		_apply_cue(target_idx)

	# Smooth audio-envelope-driven talking portrait (replaces marionette timer flapping)
	_update_talking_portrait(delta)

	_update_3d_choreography(delta)

	if _elapsed >= TOTAL_DURATION:
		_paused = true
		if _pause_btn != null:
			_pause_btn.text = "PLAY"


func _update_3d_choreography(delta: float) -> void:
	if _camera == null or _dauntless_rig == null:
		return

	if _elapsed < ACT_I_END:
		# Act I: Hero orbital fly-around of RANS Dauntless at Highgate
		var p: float = _elapsed / ACT_I_END
		var ang: float = lerpf(-0.55, 0.65, p)
		var cam_pos: Vector3 = Vector3(cos(ang) * 30.0, 9.5 - p * 2.5, sin(ang) * 30.0)
		_camera.look_at_from_position(cam_pos, Vector3(0.0, 0.4, 0.0), Vector3.UP)
		_dauntless_rig.position = Vector3(0.0, sin(_elapsed * 0.6) * 0.25, 0.0)
		_dauntless_rig.rotation_degrees = Vector3(0.0, 0.0, sin(_elapsed * 0.4) * 2.2)
	elif _elapsed < ACT_II_END:
		# Act II: Close broadside & 6-nozzle stern drive inspection pan
		var p2: float = (_elapsed - ACT_I_END) / (ACT_II_END - ACT_I_END)
		var cam_x: float = lerpf(15.5, -18.5, p2)
		var cam_z: float = lerpf(14.5, 16.5, p2)
		_camera.look_at_from_position(Vector3(cam_x, 4.2 + sin(p2 * PI) * 2.4, cam_z), Vector3(lerpf(3.0, -7.0, p2), 0.2, 0.0), Vector3.UP)
	elif _elapsed < ACT_IIIA_END:
		# Act III-A: Hero 3D close-up of RANS-EW Mirage with 4x holographic ghost echoes
		var p3: float = (_elapsed - ACT_II_END) / (ACT_IIIA_END - ACT_II_END)
		_mirage_rig.rotation_degrees = Vector3(8.0, p3 * 165.0 - 35.0, -10.0)
		var bloom: float = smoothstep(0.15, 0.75, p3)
		for gi in range(_ghost_nodes.size()):
			var angle: float = float(gi) * (TAU / 4.0) + _elapsed * 1.4
			var rad: float = 2.4 * bloom
			_ghost_nodes[gi].position = Vector3(
				-0.6 + sin(angle) * 0.4,
				cos(angle) * rad,
				sin(angle) * rad
			)
			_ghost_nodes[gi].visible = (bloom > 0.05)
		_camera.look_at_from_position(Vector3(0.0, 1.8, 128.8), Vector3(0.0, 0.0, 120.0), Vector3.UP)
	elif _elapsed < ACT_IIIB_END:
		# Act III-B: Live Mixed Glaive + Mirage Broadside Launch from Dauntless
		if not _salvo_spawned:
			_spawn_mixed_salvo_demo()
		var p3b: float = (_elapsed - ACT_IIIA_END) / (ACT_IIIB_END - ACT_IIIA_END)
		_camera.look_at_from_position(Vector3(24.0 + p3b * 12.0, 11.0, 26.0), Vector3(12.0 * p3b, 0.0, 0.0), Vector3.UP)
		for b in _salvo_birds:
			b["age"] = float(b["age"]) + delta
			var age: float = float(b["age"])
			var n: Node3D = b["node"]
			if n == null or not is_instance_valid(n):
				continue
			if age < 0.0:
				n.visible = false
			else:
				n.visible = true
				var pos: Vector3 = b["start"] + b["vel"] * age
				n.position = pos
				n.look_at(pos + b["vel"], Vector3.UP)
	else:
		# Act IV: Heroic full-burn flagship departure flyby
		if _salvo_spawned:
			_clear_salvo_demo()
		var p4: float = (_elapsed - ACT_IIIB_END) / maxf(1.0, TOTAL_DURATION - ACT_IIIB_END)
		_dauntless_rig.position = Vector3(lerpf(-6.0, 24.0, p4 * p4), 0.0, 0.0)
		_camera.look_at_from_position(Vector3(22.0, 5.5, 19.0), _dauntless_rig.position + Vector3(2.0, 0.0, 0.0), Vector3.UP)


func _apply_cue(idx: int) -> void:
	_active_cue_idx = idx
	if idx < 0 or idx >= _cues.size():
		return
	var c: Dictionary = _cues[idx]
	var act_num: int = int(c["act"])
	var accent: Color = c["accent"]
	_act_label.text = str(c["act_title"])
	_speaker_name_label.text = str(c["speaker_name"])
	_speaker_name_label.add_theme_color_override("font_color", accent)
	_speaker_role_label.text = str(c["speaker_role"])
	_subtitle_label.text = str(c["sub"])

	for i in range(_act_buttons.size()):
		var is_cur: bool = ((i + 1) == act_num)
		_act_buttons[i].modulate = Color(1.15, 1.15, 1.15) if is_cur else Color(0.75, 0.80, 0.86)

	_play_voice_for_cue(c)
	_cur_mouth_frame = 0
	_mouth_hold_timer = 0.0
	_voice_env = 0.0
	if _speaker_portrait != null:
		var init_tex: Texture2D = _portrait_textures.get("%s_0" % str(c["speaker_key"]), null)
		if init_tex != null:
			_speaker_portrait.texture = init_tex
		if _speaker_portrait_overlay != null:
			_speaker_portrait_overlay.texture = init_tex
			_speaker_portrait_overlay.modulate.a = 0.0
	_rebuild_dossier(act_num)


func _update_talking_portrait(delta: float) -> void:
	if _active_cue_idx < 0 or _active_cue_idx >= _cues.size() or _speaker_portrait == null:
		return
	var skey: String = str(_cues[_active_cue_idx]["speaker_key"])
	var speaking_now: bool = (_voice_player != null and _voice_player.playing and not _voice_player.stream_paused)

	# 1. Sample live AudioServer bus peak loudness (syllable-accurate!)
	var target_env: float = 0.0
	if speaking_now and not _muted:
		var bus_idx: int = AudioServer.get_bus_index(_voice_player.bus)
		if bus_idx >= 0:
			var peak_l: float = AudioServer.get_bus_peak_volume_left_db(bus_idx, 0)
			var peak_r: float = AudioServer.get_bus_peak_volume_right_db(bus_idx, 0)
			var peak_db: float = maxf(peak_l, peak_r)
			target_env = clampf((peak_db + 42.0) / 30.0, 0.0, 1.0)
	var rate: float = 18.0 if target_env > _voice_env else 9.0
	_voice_env = lerpf(_voice_env, target_env, clampf(delta * rate, 0.0, 1.0))

	# 2. Natural eye blink timer (uses blink portrait when available)
	_blink_cooldown -= delta
	if _blink_cooldown <= 0.0 and _blink_remaining <= 0.0:
		_blink_remaining = 0.14
		_blink_cooldown = 3.6 + fmod(_elapsed * 1.73, 2.8)
	if _blink_remaining > 0.0:
		_blink_remaining = maxf(0.0, _blink_remaining - delta)

	# 3. Hysteresis-damped mouth state: closed on silence/breaths, mid on normal speech, open only on stressed peaks
	_mouth_hold_timer = maxf(0.0, _mouth_hold_timer - delta)
	var desired_frame: int = 0
	if _voice_env > 0.62:
		desired_frame = 2
	elif _voice_env > 0.20:
		desired_frame = 1
	else:
		desired_frame = 0

	var use_blink: bool = (_blink_remaining > 0.0 and _voice_env < 0.35 and _portrait_textures.has("%s_blink" % skey))
	var next_key: String = "%s_blink" % skey if use_blink else "%s_%d" % [skey, desired_frame]
	if use_blink or (desired_frame != _cur_mouth_frame and _mouth_hold_timer <= 0.0):
		var next_tex: Texture2D = _portrait_textures.get(next_key, _portrait_textures.get("%s_0" % skey, null))
		if next_tex != null and _speaker_portrait_overlay != null and next_tex != _speaker_portrait_overlay.texture:
			_speaker_portrait.texture = _speaker_portrait_overlay.texture if _speaker_portrait_overlay.texture != null else next_tex
			_speaker_portrait_overlay.texture = next_tex
			_portrait_crossfade = 0.0
			if not use_blink:
				_cur_mouth_frame = desired_frame
				_mouth_hold_timer = 0.085

	# Smoothly crossfade between previous and target portrait frames (eliminates puppet snapping)
	if _speaker_portrait_overlay != null:
		_portrait_crossfade = minf(1.0, _portrait_crossfade + delta * 14.0)
		_speaker_portrait_overlay.modulate.a = _portrait_crossfade

	# 4. Subtle living camera breath & micro-sway
	var breath_scale: float = 1.03 + sin(_elapsed * 1.4) * 0.008 + _voice_env * 0.012
	var sway_y: float = sin(_elapsed * 1.9) * 1.0 - _voice_env * 1.4
	_speaker_portrait.scale = Vector2(breath_scale, breath_scale)
	_speaker_portrait.position = Vector2(0.0, sway_y)
	if _speaker_portrait_overlay != null:
		_speaker_portrait_overlay.scale = Vector2(breath_scale, breath_scale)
		_speaker_portrait_overlay.position = Vector2(0.0, sway_y)

	# 5. Live 12-bar subspace voice equalizer
	var eq_col: Color = _cues[_active_cue_idx]["accent"]
	for bi in range(_eq_bars.size()):
		var bar: ColorRect = _eq_bars[bi]
		var center_w: float = 1.0 - absf((float(bi) - 5.5) / 6.0)
		var wave: float = 0.55 + 0.45 * sin(_elapsed * (11.0 + float(bi) * 1.7) + float(bi))
		var h: float = 2.0 + _voice_env * 10.5 * center_w * wave
		bar.offset_top = -h
		bar.color = eq_col if _voice_env > 0.12 else COLOR_MUTED


func _play_voice_for_cue(c: Dictionary) -> void:
	if _voice_player == null:
		return
	var vid: String = str(c.get("voice_id", ""))
	if vid.is_empty() or not _voice_streams.has(vid):
		return
	_voice_player.stop()
	_voice_player.stream = _voice_streams[vid]
	_voice_player.volume_db = -80.0 if _muted else 0.0
	var offset_s: float = maxf(0.0, _elapsed - float(c.get("t", 0.0)))
	_voice_player.play(offset_s)
	_voice_player.stream_paused = _paused


func _rebuild_dossier(act_num: int) -> void:
	if _dossier_body == null:
		return
	for ch in _dossier_body.get_children():
		ch.queue_free()

	match act_num:
		1:
			_status_label.text = "OPTICAL RECON FEED  ·  HIGHGATE SLIPWAY 01  ·  RANS DAUNTLESS (BC-22)"
			_dossier_badge.text = "HIGHGATE COMMAND ORDER  ·  PROMOTION"
			_dossier_title.text = "COMMODORE %s" % _commander_name.to_upper()
			_add_dossier_line("RANK PROMOTION", "%s  →  COMMODORE" % _prev_rank.to_upper(), COLOR_GOLD)
			_add_dossier_line("PREVIOUS FLAGSHIP", "RANS Warspite (CL-14)", COLOR_MUTED)
			_add_dossier_line("NEW FLAGSHIP", "RANS Dauntless (BC-22)", COLOR_CYAN)
			_add_dossier_line("ASSIGNMENT", "Task Force 14.2 — Act III Counter-Offensive", COLOR_GREEN)
		2:
			_status_label.text = "ENGINEERING TELEMETRY  ·  DAUNTLESS-CLASS FAST BATTLECRUISER"
			_dossier_badge.text = "HULL COMPARISON  ·  WARSPITE VS. DAUNTLESS"
			_dossier_title.text = "RANS DAUNTLESS (BC-22)"
			_add_dossier_line("BROADSIDE TUBES", "6  →  12 TUBES (+100% SALVO)", COLOR_CYAN)
			_add_dossier_line("ACCELERATION", "430 G  →  480 G (+50 G HIGH-G)", COLOR_GREEN)
			_add_dossier_line("HULL / SIDEWALL", "100 / 110  →  170 / 165 HP", COLOR_TEXT)
			_add_dossier_line("MISSILE MAGAZINE", "36 (+1 Pod)  →  96 (+2 Pods)", COLOR_GOLD)
			_add_dossier_line("FLIP / ROLL TIME", "16s / 10s  →  14s / 9s", COLOR_CYAN)
		3:
			_status_label.text = "BUWEAPS ORDNANCE TRIAL  ·  PROJECT MIRAGE (RANS-EW MIRAGE)"
			_dossier_badge.text = "CLASSIFIED BREAKTHROUGH  ·  EW PEN-AID"
			_dossier_title.text = "RANS-EW MIRAGE MISSILE"
			_add_dossier_line("FALSE SIGNATURES", "4× STRIKE GHOSTS PER MISSILE", COLOR_MIRAGE)
			_add_dossier_line("MIXED SALVO EFFECT", "+35% ENEMY CM / PD CONFUSION", COLOR_CYAN)
			_add_dossier_line("DRIVE ENVELOPE", "2-STAGE · 10.2 LM (GLAIVE MATCHED)", COLOR_GREEN)
			_add_dossier_line("DOCTRINE", "Mix into Glaive/Starlance waves to overwhelm Vaelor interceptors", COLOR_TEXT)
		_:
			_status_label.text = "HIGHGATE DEPARTURE  ·  RANS DAUNTLESS (BC-22) UNDERWAY"
			_dossier_badge.text = "CAMPAIGN STATUS UPDATED  ·  ACT III"
			_dossier_title.text = "COMMISSIONING COMPLETE"
			_add_dossier_line("RANS R&D TIER", "+1 (Project Mirage Operational)", COLOR_CYAN)
			_add_dossier_line("RANS SENSOR / EW", "+1 (Mixed-Salvo Ghost Doctrine)", COLOR_MIRAGE)
			_add_dossier_line("RANS POLITICAL WILL", "+1 (New Flagship Commissioned)", COLOR_GREEN)
			_add_dossier_line("RNI INTEL REGISTRY", "Dauntless (BC-22) & Mirage Unlocked", COLOR_GOLD)


func _add_dossier_line(k: String, v: String, val_color: Color) -> void:
	var row: VBoxContainer = VBoxContainer.new()
	row.add_theme_constant_override("separation", 1)
	var kl: Label = Label.new()
	kl.text = k
	kl.add_theme_font_size_override("font_size", 10)
	kl.add_theme_color_override("font_color", COLOR_MUTED)
	row.add_child(kl)
	var vl: Label = Label.new()
	vl.text = v
	vl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vl.add_theme_font_size_override("font_size", 13)
	vl.add_theme_color_override("font_color", val_color)
	row.add_child(vl)
	_dossier_body.add_child(row)


func _make_button(label_text: String, border_col: Color) -> Button:
	var b: Button = Button.new()
	b.text = label_text
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", COLOR_TEXT)
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.10, 0.17, 0.92)
	st.border_color = border_col
	st.set_border_width_all(1)
	st.set_corner_radius_all(4)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	b.add_theme_stylebox_override("normal", st)
	return b


func _jump_to_time(t: float) -> void:
	_elapsed = clampf(t, 0.0, TOTAL_DURATION)
	_paused = false
	if _pause_btn != null:
		_pause_btn.text = "PAUSE"
	if _elapsed < ACT_IIIA_END or _elapsed >= ACT_IIIB_END:
		_clear_salvo_demo()
	_active_cue_idx = -1


func _toggle_pause() -> void:
	_paused = not _paused
	if _pause_btn != null:
		_pause_btn.text = "RESUME" if _paused else "PAUSE"
	if _voice_player != null:
		_voice_player.stream_paused = _paused


func _toggle_mute() -> void:
	_muted = not _muted
	if _mute_btn != null:
		_mute_btn.text = "AUDIO: MUTE" if _muted else "AUDIO: ON"
	if _voice_player != null:
		_voice_player.volume_db = -80.0 if _muted else 0.0


func _restart_playback() -> void:
	_clear_salvo_demo()
	if _voice_player != null:
		_voice_player.stop()
	_elapsed = 0.0
	_paused = false
	_finished = false
	_active_cue_idx = -1
	if _pause_btn != null:
		_pause_btn.text = "PAUSE"
	_apply_cue(0)


func _complete_event() -> void:
	if _finished:
		return
	_finished = true
	if _voice_player != null:
		_voice_player.stop()
	var camp: Node = get_node_or_null("/root/CampaignState")
	if camp != null and camp.has_method("mark_dauntless_event_seen"):
		camp.mark_dauntless_event_seen()
	event_finished.emit()
	if get_tree() != null and get_tree().current_scene == self:
		get_tree().change_scene_to_file("res://scenes/sector_map.tscn")
