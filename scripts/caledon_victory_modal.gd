class_name CaledonVictoryModal
extends Control

signal inspect_requested
signal replay_requested
signal sector_map_requested

const COLOR_BACKDROP: Color = Color(0.012, 0.025, 0.040, 0.92)
const COLOR_PANEL: Color = Color(0.036, 0.068, 0.098, 0.98)
const COLOR_EDGE: Color = Color(0.20, 0.56, 0.48, 0.95)
const COLOR_TEXT: Color = Color(0.90, 0.96, 0.98)
const COLOR_MUTED: Color = Color(0.56, 0.72, 0.78)
const COLOR_CALEDON: Color = Color(0.32, 0.92, 0.68)
const COLOR_GHOST: Color = Color(0.36, 0.86, 1.0)
const COLOR_GOLD: Color = Color(1.0, 0.84, 0.38)
const COLOR_ALERT: Color = Color(0.96, 0.36, 0.34)

const VIDEO_INTEL_PATH: String = "res://assets/video/victory_caledon_intel.ogv"
const VIDEO_UNID_PATH: String = "res://assets/video/victory_caledon_unid.ogv"
const VIDEO_M02A_VICTORY_PATH: String = "res://assets/video/victory_m02a.ogv"
const VIDEO_M02A_ABORTED_PATH: String = "res://assets/video/aborted_m02a.ogv"
const VIDEO_M02B_VICTORY_PATH: String = "res://assets/video/victory_m02b.ogv"
const VIDEO_M02B_PARTIAL_PATH: String = "res://assets/video/partial_m02b.ogv"
const VIDEO_M03_VICTORY_PATH: String = "res://assets/video/victory_m03.ogv"
const VIDEO_M03_ABORTED_PATH: String = "res://assets/video/aborted_m03.ogv"
const VIDEO_M04_VICTORY_PATH: String = "res://assets/video/victory_m04.ogv"
const VIDEO_M04_PARTIAL_PATH: String = "res://assets/video/partial_m04.ogv"
const VIDEO_M05_VICTORY_PATH: String = "res://assets/video/victory_m05.ogv"
const VIDEO_M06_VICTORY_PATH: String = "res://assets/video/victory_m06.ogv"
const VIDEO_M07_VICTORY_PATH: String = "res://assets/video/victory_m07.ogv"
const VIDEO_M08_VICTORY_PATH: String = "res://assets/video/victory_m08.ogv"
const VIDEO_M09_VICTORY_PATH: String = "res://assets/video/victory_m09.ogv"

const CUES_INTEL: Array[Dictionary] = [
	{"t": 0.0, "sub": "[MACALLISTER] \"Welcome to Caledon Prime orbit, Warspite. Please accept our deepest apologies that our pickets failed to detect and pursue those raiders ourselves.\""},
	{"t": 7.4, "sub": "[HALDANE] \"This criminal attack by the Vaelor Hegemony disgusts us. We will file a formal protest with the USFN — and build a lasting, fruitful partnership with the Republic.\""}
]

const CUES_UNID: Array[Dictionary] = [
	{"t": 0.0, "sub": "[MACALLISTER] \"Welcome to Caledon Prime orbit, Warspite. Please accept our deepest apologies that our pickets failed to detect and pursue those raiders ourselves.\""},
	{"t": 7.4, "sub": "[HALDANE] \"This criminal ambush by unflagged raiders disgusts us all. We will investigate thoroughly — and Caledon is eager to build a lasting, fruitful partnership with the Republic.\""}
]

const CUES_M02A_VICTORY: Array[Dictionary] = [
	{"t": 0.0, "sub": "[ADM. VANCE] \"Outstanding work, Commander. Intelligence confirms Anvil Station is gone. You just starved Vaelor's entire raider fleet of missile pods.\""},
	{"t": 8.2, "sub": "[ADM. VANCE] \"Return to sector command—the initiative is ours. Vance out.\""}
]

const CUES_M02A_ABORTED: Array[Dictionary] = [
	{"t": 0.0, "sub": "[ADM. VANCE] \"You made the right call saving Warspite, Commander. But Anvil Station is still arming Vaelor's fleet.\""},
	{"t": 7.2, "sub": "[ADM. VANCE] \"Expect a harder push toward Vespera—regroup at sector command. Vance out.\""}
]

const CUES_M02B_VICTORY: Array[Dictionary] = [
	{"t": 0.0, "sub": "[CMDR. THORNE] \"Outstanding work, Captain. Starlight's intact nav-core unmasks Vaelor and pinpoints their depot in Tarsis Reach.\""},
	{"t": 6.2, "sub": "[ADM. VANCE] \"You protected neutral lanes, beat their ambush, and gave us the smoking gun. Prepare for Operation Starfall.\""}
]

const CUES_M02B_PARTIAL: Array[Dictionary] = [
	{"t": 0.0, "sub": "[CMDR. THORNE] \"Salvage from Starlight confirms Vaelor Hegemony origin. Without an intact nav-core, triangulating Tarsis Reach will take longer—giving them time to reinforce.\""},
	{"t": 7.2, "sub": "[ADM. VANCE] \"You broke their ambush and kept the Kagura lanes clear, Captain. Stand by for updated strike orders. Vance out.\""}
]

const CUES_M03_VICTORY: Array[Dictionary] = [
	{
		"t": 0.0,
		"speaker_1": "DR. HENRIK LINDQVIST",
		"speaker_2": "ALCYONE NAVY R&D DIRECTORATE  (BUWEAPS)",
		"sub": "[DR. LINDQVIST] \"Commander, your combat telemetry is extraordinary. The two-stage Glaive matched their range and shattered the bastion. High Command has authorized mass production to retrofit the fleet.\""
	},
	{
		"t": 13.6,
		"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
		"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
		"sub": "[ADM. VANCE] \"Well done, Commander. You kept the New Geneva gate open and escaped before Veridian's main fleet closed in. Rest your crews. Once we refit with Glaives, we strike back.\""
	}
]

const CUES_M03_ABORTED: Array[Dictionary] = [
	{
		"t": 0.0,
		"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
		"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
		"sub": "[ADM. VANCE] \"You saved the task force, Commander, and Lindqvist got partial telemetry. Still, the bastion survived, the New Geneva gate will close, and our Glaive retrofit is delayed.\""
	}
]

const CUES_M04_VICTORY: Array[Dictionary] = [
	{
		"t": 0.0,
		"speaker_1": "DR. HENRIK LINDQVIST",
		"speaker_2": "ALCYONE NAVY R&D DIRECTORATE  (BUWEAPS)",
		"sub": "[DR. LINDQVIST] \"Commander, the Caledon electronics have reached our orbital factories in Vespera. Full-scale Glaive missile production is now underway.\""
	},
	{
		"t": 8.0,
		"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
		"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
		"sub": "[ADM. VANCE] \"Outstanding escort work in New Geneva, Commander. With the Glaive in mass production, the Republic can finally hit back. Vance out.\""
	}
]

const CUES_M04_PARTIAL: Array[Dictionary] = [
	{
		"t": 0.0,
		"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
		"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
		"sub": "[ADM. VANCE] \"You fought hard in New Geneva, Commander, but losing so many freighters is a painful blow to our war effort.\""
	},
	{
		"t": 8.0,
		"speaker_1": "DR. HENRIK LINDQVIST",
		"speaker_2": "ALCYONE NAVY R&D DIRECTORATE  (BUWEAPS)",
		"sub": "[DR. LINDQVIST] \"We salvaged enough Caledon electronics to keep Vespera running, though full fleet Glaive retrofits will be delayed.\""
	}
]

const CUES_M05_VICTORY: Array[Dictionary] = [
	{
		"t": 0.0,
		"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
		"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
		"sub": "[ADM. VANCE] \"Outstanding work, Captain. The USFN Herald translated safely into hyper, and the Federal investigators witnessed the ambush firsthand.\""
	},
	{
		"t": 9.0,
		"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
		"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
		"sub": "[ADM. VANCE] \"We can only hope Concordia will wake up now and see the truth. Stand by for new orders.\""
	}
]

var _portrait_rect: TextureRect
var _video_player: VideoStreamPlayer
var _stream_intel: VideoStreamTheora
var _stream_unid: VideoStreamTheora
var _stream_m02a_victory: VideoStreamTheora
var _stream_m02a_aborted: VideoStreamTheora
var _stream_m02b_victory: VideoStreamTheora
var _stream_m02b_partial: VideoStreamTheora
var _stream_m03_victory: VideoStreamTheora
var _stream_m03_aborted: VideoStreamTheora
var _stream_m04_victory: VideoStreamTheora
var _stream_m04_partial: VideoStreamTheora
var _stream_m05_victory: VideoStreamTheora
var _stream_m06_victory: VideoStreamTheora
var _stream_m07_victory: VideoStreamTheora
var _stream_m08_victory: VideoStreamTheora
var _stream_m09_victory: VideoStreamTheora
var _feed_overlay: CaledonFeedOverlay
var _header_sub_label: Label
var _header_title_label: Label
var _subtitle_label: Label
var _status_label: Label
var _intel_badge_label: Label
var _summary_label: Label
var _replay_btn: Button
var _comm_bus_idx: int = -1
var _has_video: bool = false
var _intel_captured: bool = false
var _starfall_mode: bool = false
var _starfall_victory: bool = false
var _ghost_trail_mode: bool = false
var _ghost_trail_full_victory: bool = false
var _glaive_mode: bool = false
var _glaive_victory: bool = true
var _lifeline_mode: bool = false
var _lifeline_victory: bool = true
var _lifeline_saved: int = 0
var _witness_mode: bool = false
var _witness_false_flag_proven: bool = false
var _twilight_mode: bool = false
var _twilight_tender_boarded: bool = false
var _broken_forge_mode: bool = false
var _broken_forge_heavy: bool = false
var _broken_forge_kills: int = 0
var _new_geneva_mode: bool = false
var _muted: bool = false
var _elapsed: float = 0.0
var _speech_level: float = 0.0
var _speaking: bool = false
var _video_start_delay: float = 0.0


class CaledonFeedOverlay extends Control:
	var elapsed: float = 0.0
	var speaking: bool = false
	var speech_level: float = 0.0
	var transmission_ended: bool = false
	var relay_live_text: String = "ORBITAL RELAY  ·  HIGHWATCH CONTROL (CALEDON PRIME)"
	var relay_end_text: String = "TRANSMISSION ENDED  ·  ORBITAL DOCKING CLEARED"
	var channel_text: String = "DIPLOMATIC CHANNEL // CSDF"
	var speaker_line_1: String = "F. MACALLISTER (HIGHWATCH) & AMB. D. HALDANE"
	var speaker_line_2: String = "CALEDON ORBITAL CONTROL & PARLIAMENTARY DELEGATION"

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		var w: float = size.x
		var h: float = size.y
		if w <= 2.0 or h <= 2.0:
			return

		var y: float = 0.0
		while y < h:
			draw_line(Vector2(0.0, y), Vector2(w, y), Color(0.0, 0.10, 0.12, 0.16), 1.0)
			y += 3.0

		var scan_y: float = fmod(elapsed * 46.0, h + 40.0) - 20.0
		draw_rect(Rect2(0.0, scan_y, w, 12.0), Color(0.30, 0.92, 0.72, 0.05), true)

		draw_rect(Rect2(0.0, 0.0, w, 30.0), Color(0.01, 0.025, 0.035, 0.72), true)
		draw_rect(Rect2(0.0, h - 42.0, w, 42.0), Color(0.01, 0.025, 0.035, 0.78), true)

		var b_col: Color = Color(0.32, 0.92, 0.68, 0.75)
		var bl: float = 16.0
		draw_line(Vector2(6, 6), Vector2(6 + bl, 6), b_col, 1.8)
		draw_line(Vector2(6, 6), Vector2(6, 6 + bl), b_col, 1.8)
		draw_line(Vector2(w - 6, 6), Vector2(w - 6 - bl, 6), b_col, 1.8)
		draw_line(Vector2(w - 6, 6), Vector2(w - 6, 6 + bl), b_col, 1.8)
		draw_line(Vector2(6, h - 6), Vector2(6 + bl, h - 6), b_col, 1.8)
		draw_line(Vector2(6, h - 6), Vector2(6, h - 6 - bl), b_col, 1.8)
		draw_line(Vector2(w - 6, h - 6), Vector2(w - 6 - bl, h - 6), b_col, 1.8)
		draw_line(Vector2(w - 6, h - 6), Vector2(w - 6, h - 6 - bl), b_col, 1.8)

		var blink: bool = fmod(elapsed, 1.1) < 0.65
		var dot_col: Color = Color(0.45, 0.55, 0.62) if transmission_ended else (Color(0.32, 0.94, 0.68) if blink else Color(0.10, 0.36, 0.26))
		draw_circle(Vector2(20.0, 15.0), 4.2, dot_col)
		var relay_txt: String = relay_end_text if transmission_ended else relay_live_text
		draw_string(font, Vector2(30.0, 19.0), relay_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.76, 0.96, 0.90))

		draw_string(
			font,
			Vector2(w - 208.0, 19.0),
			channel_text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			10,
			Color(1.0, 0.84, 0.42, 0.92)
		)

		var bar_x: float = 16.0
		var bar_base_y: float = h - 10.0
		for i in range(18):
			var energy: float = 0.08
			if speaking and not transmission_ended:
				var f1: float = absf(sin(elapsed * (10.0 + float(i) * 0.9) + float(i) * 1.3))
				var f2: float = absf(cos(elapsed * (15.0 - float(i) * 0.4) + float(i) * 0.7))
				var bell: float = 1.0 - absf((float(i) / 17.0) - 0.5) * 1.05
				var amp: float = maxf(0.22, speech_level)
				energy = clampf((0.18 + 0.88 * f1 * f2) * bell * amp * 1.25, 0.08, 1.0)
			var bh: float = 3.0 + energy * 22.0
			var wcol: Color = Color(0.32, 0.92, 0.68, 0.88) if speaking else Color(0.32, 0.56, 0.52, 0.45)
			draw_rect(Rect2(bar_x + float(i) * 6.0, bar_base_y - bh, 4.0, bh), wcol, true)

		draw_string(
			font,
			Vector2(w - 318.0, h - 22.0),
			speaker_line_1,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			10,
			Color(1.0, 0.86, 0.48)
		)
		draw_string(
			font,
			Vector2(w - 318.0, h - 9.0),
			speaker_line_2,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			9,
			Color(0.68, 0.88, 0.84)
		)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_comm_bus_idx = AudioServer.get_bus_index("ADMIRAL_COMM")
	_build_ui()
	_load_portrait()
	_preload_videos()


func _preload_videos() -> void:
	if ResourceLoader.exists(VIDEO_INTEL_PATH) or FileAccess.file_exists(ProjectSettings.globalize_path(VIDEO_INTEL_PATH)):
		_stream_intel = VideoStreamTheora.new()
		_stream_intel.file = VIDEO_INTEL_PATH
	if ResourceLoader.exists(VIDEO_UNID_PATH) or FileAccess.file_exists(ProjectSettings.globalize_path(VIDEO_UNID_PATH)):
		_stream_unid = VideoStreamTheora.new()
		_stream_unid.file = VIDEO_UNID_PATH
	if ResourceLoader.exists(VIDEO_M02A_VICTORY_PATH) or FileAccess.file_exists(ProjectSettings.globalize_path(VIDEO_M02A_VICTORY_PATH)):
		_stream_m02a_victory = VideoStreamTheora.new()
		_stream_m02a_victory.file = VIDEO_M02A_VICTORY_PATH
	if ResourceLoader.exists(VIDEO_M02A_ABORTED_PATH) or FileAccess.file_exists(ProjectSettings.globalize_path(VIDEO_M02A_ABORTED_PATH)):
		_stream_m02a_aborted = VideoStreamTheora.new()
		_stream_m02a_aborted.file = VIDEO_M02A_ABORTED_PATH


func _active_cues() -> Array[Dictionary]:
	if _new_geneva_mode:
		return [
			{
				"t": 0.0,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"Commander, well done. By shattering Vaelor's assault force at New Geneva, you have broken their encirclement strategy and kept the Republic's supply lifeline open.\""
			},
			{
				"t": 12.0,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"The Hegemony counted on starving us into a truce. Instead, their Dominion troopships are wreckage in New Geneva orbit. Stand by for new orders.\""
			}
		]
	if _broken_forge_mode:
		return [
			{
				"t": 0.0,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"You drove the intruders out of Vespera, Commander, yet Aurelia's orbital factories lie in ruins. There was nothing you could have done against a dark ballistic strike.\""
			},
			{
				"t": 15.0,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"Alcyone is on the brink of surrender, and the House of Commons is in uproar. Hold your crews together—everything now depends on R&D's breakthrough. Vance out.\""
			}
		]
	if _twilight_mode:
		if _twilight_tender_boarded:
			return [
				{
					"t": 0.0,
					"speaker_1": "GOVERNOR TAREK SOLIS",
					"speaker_2": "ELECTED PLANETARY GOVERNOR  ·  CINDER I (ASHFALL)",
					"sub": "[GOV. SOLIS] \"Welcome to Ashfall orbit, Task Force 14.2! Your Marines' capture of Vaelor arms manifests aboard Furnace Queen has shattered the Brotherhood's lies. Cinder stands with Alcyone!\""
				}
			]
		return [
			{
				"t": 0.0,
				"speaker_1": "GOVERNOR TAREK SOLIS",
				"speaker_2": "ELECTED PLANETARY GOVERNOR  ·  CINDER I (ASHFALL)",
				"sub": "[GOV. SOLIS] \"Welcome to Ashfall orbit, Warspite! You broke the Brotherhood's LAC swarm, eliminated Furnace Queen, and delivered Mercury intact. Cinder is proud to sign the Alliance and Superconductor Accord!\""
			}
		]
	if _witness_mode:
		return CUES_M05_VICTORY
	if _lifeline_mode:
		return CUES_M04_VICTORY if _lifeline_victory else CUES_M04_PARTIAL
	if _glaive_mode:
		return CUES_M03_VICTORY if _glaive_victory else CUES_M03_ABORTED
	if _ghost_trail_mode:
		return CUES_M02B_VICTORY if _ghost_trail_full_victory else CUES_M02B_PARTIAL
	if _starfall_mode:
		return CUES_M02A_VICTORY if _starfall_victory else CUES_M02A_ABORTED
	return CUES_INTEL if _intel_captured else CUES_UNID


func start_victory_call(intel_captured: bool, summary_text: String, muted: bool = false) -> void:
	_broken_forge_mode = false
	_witness_mode = false
	_twilight_mode = false
	_lifeline_mode = false
	_glaive_mode = false
	_starfall_mode = false
	_ghost_trail_mode = false
	_intel_captured = intel_captured
	_muted = muted
	_summary_label.text = summary_text
	if _header_sub_label != null:
		_header_sub_label.text = "INCOMING DIPLOMATIC COMM  ·  CALEDON PRIME ORBIT"
	if _header_title_label != null:
		_header_title_label.text = "MISSION 01 VICTORY — WELCOME TO CALEDON PRIME"
	if _replay_btn != null:
		_replay_btn.text = "REPLAY M01"
	if _feed_overlay != null:
		_feed_overlay.relay_live_text = "ORBITAL RELAY  ·  HIGHWATCH CONTROL (CALEDON PRIME)"
		_feed_overlay.relay_end_text = "TRANSMISSION ENDED  ·  ORBITAL DOCKING CLEARED"
		_feed_overlay.channel_text = "DIPLOMATIC CHANNEL // CSDF"
		_feed_overlay.speaker_line_1 = "F. MACALLISTER (HIGHWATCH) & AMB. D. HALDANE"
		_feed_overlay.speaker_line_2 = "CALEDON ORBITAL CONTROL & PARLIAMENTARY DELEGATION"
	_load_portrait("res://assets/portraits/caledon_welcome.jpg")
	if _intel_captured:
		_intel_badge_label.text = "VAELOR HEGEMONY UNMASKED — USFN PROTEST FILED"
		_intel_badge_label.add_theme_color_override("font_color", COLOR_GOLD)
	else:
		_intel_badge_label.text = "RAIDERS UNIDENTIFIED — CALEDON INQUIRY OPENED"
		_intel_badge_label.add_theme_color_override("font_color", COLOR_GHOST)

	var active_stream: VideoStreamTheora = _stream_intel if _intel_captured else _stream_unid
	_start_stream(active_stream, "INCOMING DIPLOMATIC COMM — CALEDON PRIME")


func start_starfall_debrief_call(is_victory: bool, summary_text: String, muted: bool = false) -> void:
	_witness_mode = false
	_twilight_mode = false
	_lifeline_mode = false
	_glaive_mode = false
	_starfall_mode = true
	_ghost_trail_mode = false
	_starfall_victory = is_victory
	_muted = muted
	_summary_label.text = summary_text
	if _header_sub_label != null:
		_header_sub_label.text = "HOME FLEET SUBSPACE DEBRIEF  ·  HIGHGATE COMMAND"
	if _header_title_label != null:
		_header_title_label.text = (
			"OPERATION STARFALL — DECISIVE VICTORY"
			if is_victory
			else "OPERATION STARFALL — RAID ABORTED (EXTRACTED)"
		)
	if _replay_btn != null:
		_replay_btn.text = "REPLAY M02A"
	if _feed_overlay != null:
		_feed_overlay.relay_live_text = "LIVE QUANTUM RELAY  ·  ALCYONE HIGHGATE"
		_feed_overlay.relay_end_text = "TRANSMISSION ENDED  ·  ORDERS LOGGED"
		_feed_overlay.channel_text = "HOME FLEET // STARLIGHT"
		_feed_overlay.speaker_line_1 = "ADM. A. VANCE & CMDR. C. THORNE (RNI)"
		_feed_overlay.speaker_line_2 = "HOME FLEET COMMAND & NAVAL INTELLIGENCE"
	_load_portrait("res://assets/portraits/starfall_briefing_duo.jpg")
	if is_victory:
		_intel_badge_label.text = "ANVIL STATION DESTROYED · -2 VHN IND / -1 ECO"
		_intel_badge_label.add_theme_color_override("font_color", COLOR_CALEDON)
	else:
		_intel_badge_label.text = "RAID ABORTED · ANVIL STATION STILL ACTIVE"
		_intel_badge_label.add_theme_color_override("font_color", COLOR_GOLD)

	# Lazy-load in case the OGV was added after _ready()
	if _stream_m02a_victory == null and (ResourceLoader.exists(VIDEO_M02A_VICTORY_PATH) or FileAccess.file_exists(ProjectSettings.globalize_path(VIDEO_M02A_VICTORY_PATH))):
		_stream_m02a_victory = VideoStreamTheora.new()
		_stream_m02a_victory.file = VIDEO_M02A_VICTORY_PATH
	if _stream_m02a_aborted == null and (ResourceLoader.exists(VIDEO_M02A_ABORTED_PATH) or FileAccess.file_exists(ProjectSettings.globalize_path(VIDEO_M02A_ABORTED_PATH))):
		_stream_m02a_aborted = VideoStreamTheora.new()
		_stream_m02a_aborted.file = VIDEO_M02A_ABORTED_PATH

	var active_stream: VideoStreamTheora = _stream_m02a_victory if is_victory else _stream_m02a_aborted
	_start_stream(active_stream, "INCOMING HOME FLEET DEBRIEF — ALCYONE HIGHGATE")


func start_ghost_trail_debrief_call(full_victory: bool, summary_text: String, muted: bool = false) -> void:
	_witness_mode = false
	_twilight_mode = false
	_lifeline_mode = false
	_glaive_mode = false
	_starfall_mode = false
	_ghost_trail_mode = true
	_ghost_trail_full_victory = full_victory
	_muted = muted
	_summary_label.text = summary_text
	if _header_sub_label != null:
		_header_sub_label.text = "HOME FLEET SUBSPACE DEBRIEF  ·  NEW GENEVA INTERDICTION"
	if _header_title_label != null:
		_header_title_label.text = (
			"GHOST TRAIL — DECISIVE VICTORY (NAV-CORE CAPTURED)"
			if full_victory
			else "GHOST TRAIL — TACTICAL VICTORY (PARTIAL INTEL)"
		)
		_header_title_label.add_theme_color_override("font_color", COLOR_CALEDON if full_victory else COLOR_GOLD)
	if _intel_badge_label != null:
		_intel_badge_label.text = (
			"VAELOR UNMASKED · TARSIS REACH COORDS SECURED"
			if full_victory
			else "VAELOR CONFIRMED · PARTIAL WRECKAGE INTEL"
		)
		_intel_badge_label.add_theme_color_override("font_color", COLOR_CALEDON if full_victory else COLOR_GOLD)
	if _feed_overlay != null:
		_feed_overlay.relay_live_text = "SUBSPACE RELAY  ·  HOME FLEET COMMAND (HIGHGATE)"
		_feed_overlay.relay_end_text = "TRANSMISSION ENDED  ·  ORDERS LOGGED"
		_feed_overlay.channel_text = "EYES-ONLY // RANS & RNI"
		_feed_overlay.speaker_line_1 = "ADM. A. VANCE & CMDR. C. THORNE (RNI)"
		_feed_overlay.speaker_line_2 = "HOME FLEET COMMAND & NAVAL INTELLIGENCE"
	if _portrait_rect != null and ResourceLoader.exists("res://assets/portraits/starfall_briefing_duo.jpg"):
		_portrait_rect.texture = load("res://assets/portraits/starfall_briefing_duo.jpg")

	if _stream_m02b_victory == null and (ResourceLoader.exists(VIDEO_M02B_VICTORY_PATH) or FileAccess.file_exists(ProjectSettings.globalize_path(VIDEO_M02B_VICTORY_PATH))):
		_stream_m02b_victory = VideoStreamTheora.new()
		_stream_m02b_victory.file = VIDEO_M02B_VICTORY_PATH
	if _stream_m02b_partial == null and (ResourceLoader.exists(VIDEO_M02B_PARTIAL_PATH) or FileAccess.file_exists(ProjectSettings.globalize_path(VIDEO_M02B_PARTIAL_PATH))):
		_stream_m02b_partial = VideoStreamTheora.new()
		_stream_m02b_partial.file = VIDEO_M02B_PARTIAL_PATH

	var active_stream: VideoStreamTheora = _stream_m02b_victory if full_victory else _stream_m02b_partial
	_start_stream(active_stream, "INCOMING HOME FLEET DEBRIEF — GHOST TRAIL")


func start_glaive_debrief_call(is_victory: bool, summary_text: String, muted: bool = false) -> void:
	_witness_mode = false
	_twilight_mode = false
	_lifeline_mode = false
	_glaive_mode = true
	_glaive_victory = is_victory
	_starfall_mode = false
	_ghost_trail_mode = false
	_muted = muted
	_summary_label.text = summary_text
	if _header_sub_label != null:
		_header_sub_label.text = "HOME FLEET & BUWEAPS SUBSPACE DEBRIEF  ·  ALCYONE HIGHGATE"
	if _header_title_label != null:
		_header_title_label.text = (
			"OPERATION GLAIVE — DECISIVE VICTORY"
			if is_victory
			else "OPERATION GLAIVE — TACTICAL WITHDRAWAL (EXTRACTED)"
		)
		_header_title_label.add_theme_color_override("font_color", COLOR_CALEDON if is_victory else COLOR_GOLD)
	if _replay_btn != null:
		_replay_btn.text = "REPLAY M03"
	if _intel_badge_label != null:
		_intel_badge_label.text = (
			"GATE BASTION DESTROYED · GLAIVE MASS PRODUCTION AUTHORIZED"
			if is_victory
			else "BASTION SURVIVED · NEW GENEVA GATE SEALED · RETROFIT DELAYED"
		)
		_intel_badge_label.add_theme_color_override("font_color", COLOR_CALEDON if is_victory else COLOR_GOLD)
	if _feed_overlay != null:
		_feed_overlay.relay_live_text = "LIVE QUANTUM RELAY  ·  ALCYONE HIGHGATE / BUWEAPS"
		_feed_overlay.relay_end_text = (
			"TRANSMISSION ENDED  ·  FLEET RETROFIT AUTHORIZED"
			if is_victory
			else "TRANSMISSION ENDED  ·  EXTRACTION LOGGED"
		)
		_feed_overlay.channel_text = "HOME FLEET // GLAIVE TRIAL"
		if is_victory:
			_feed_overlay.speaker_line_1 = "DR. HENRIK LINDQVIST"
			_feed_overlay.speaker_line_2 = "ALCYONE NAVY R&D DIRECTORATE  (BUWEAPS)"
		else:
			_feed_overlay.speaker_line_1 = "FLEET ADMIRAL ALISTAIR VANCE"
			_feed_overlay.speaker_line_2 = "CINC REPUBLIC HOME FLEET  (RANS)"
	_load_portrait("res://assets/portraits/dr_lindqvist.jpg" if is_victory else "res://assets/portraits/admiral_vance.jpg")

	if _stream_m03_victory == null and (ResourceLoader.exists(VIDEO_M03_VICTORY_PATH) or FileAccess.file_exists(ProjectSettings.globalize_path(VIDEO_M03_VICTORY_PATH))):
		_stream_m03_victory = VideoStreamTheora.new()
		_stream_m03_victory.file = VIDEO_M03_VICTORY_PATH
	if _stream_m03_aborted == null and (ResourceLoader.exists(VIDEO_M03_ABORTED_PATH) or FileAccess.file_exists(ProjectSettings.globalize_path(VIDEO_M03_ABORTED_PATH))):
		_stream_m03_aborted = VideoStreamTheora.new()
		_stream_m03_aborted.file = VIDEO_M03_ABORTED_PATH

	var active_stream: VideoStreamTheora = _stream_m03_victory if is_victory else _stream_m03_aborted
	_start_stream(active_stream, "INCOMING HOME FLEET DEBRIEF — OPERATION GLAIVE")


func start_lifeline_debrief_call(is_victory: bool, freighters_saved: int, summary_text: String, muted: bool = false) -> void:
	_witness_mode = false
	_twilight_mode = false
	_lifeline_mode = true
	_lifeline_victory = is_victory
	_lifeline_saved = freighters_saved
	_glaive_mode = false
	_starfall_mode = false
	_ghost_trail_mode = false
	_muted = muted
	_summary_label.text = summary_text
	if _header_sub_label != null:
		_header_sub_label.text = "HOME FLEET & BUWEAPS SUBSPACE DEBRIEF  ·  VESPERA ORBITAL FOUNDRIES"
	if _header_title_label != null:
		_header_title_label.text = (
			("OPERATION LIFELINE — DECISIVE VICTORY (%d/6 FREIGHTERS)" % freighters_saved)
			if (is_victory and freighters_saved >= 5)
			else (
				("OPERATION LIFELINE — TACTICAL VICTORY (%d/6 FREIGHTERS)" % freighters_saved)
				if is_victory
				else ("OPERATION LIFELINE — PARTIAL VICTORY (%d/6 FREIGHTERS)" % freighters_saved)
			)
		)
		_header_title_label.add_theme_color_override("font_color", COLOR_CALEDON if is_victory else COLOR_GOLD)
	if _replay_btn != null:
		_replay_btn.text = "REPLAY M04"
	if _intel_badge_label != null:
		_intel_badge_label.text = (
			"CALEDON ELECTRONICS DELIVERED · VESPERA GLAIVE PRODUCTION AT FULL CAPACITY"
			if is_victory
			else "HEAVY CONVOY LOSSES · GLAIVE FLEET RETROFIT SCHEDULE DELAYED"
		)
		_intel_badge_label.add_theme_color_override("font_color", COLOR_CALEDON if is_victory else COLOR_GOLD)
	if _feed_overlay != null:
		_feed_overlay.relay_live_text = "LIVE QUANTUM RELAY  ·  VESPERA FOUNDRIES / HIGHGATE"
		_feed_overlay.relay_end_text = (
			"TRANSMISSION ENDED  ·  CONVOY DELIVERY LOGGED"
			if is_victory
			else "TRANSMISSION ENDED  ·  PARTIAL SHIPMENT LOGGED"
		)
		_feed_overlay.channel_text = "HOME FLEET // LIFELINE"
		if is_victory:
			_feed_overlay.speaker_line_1 = "DR. HENRIK LINDQVIST"
			_feed_overlay.speaker_line_2 = "ALCYONE NAVY R&D DIRECTORATE  (BUWEAPS)"
		else:
			_feed_overlay.speaker_line_1 = "FLEET ADMIRAL ALISTAIR VANCE"
			_feed_overlay.speaker_line_2 = "CINC REPUBLIC HOME FLEET  (RANS)"
	_load_portrait("res://assets/portraits/dr_lindqvist.jpg" if is_victory else "res://assets/portraits/admiral_vance.jpg")

	if _stream_m04_victory == null and (ResourceLoader.exists(VIDEO_M04_VICTORY_PATH) or FileAccess.file_exists(ProjectSettings.globalize_path(VIDEO_M04_VICTORY_PATH))):
		_stream_m04_victory = VideoStreamTheora.new()
		_stream_m04_victory.file = VIDEO_M04_VICTORY_PATH
	if _stream_m04_partial == null and (ResourceLoader.exists(VIDEO_M04_PARTIAL_PATH) or FileAccess.file_exists(ProjectSettings.globalize_path(VIDEO_M04_PARTIAL_PATH))):
		_stream_m04_partial = VideoStreamTheora.new()
		_stream_m04_partial.file = VIDEO_M04_PARTIAL_PATH

	var active_stream: VideoStreamTheora = _stream_m04_victory if is_victory else _stream_m04_partial
	_start_stream(active_stream, "INCOMING HOME FLEET DEBRIEF — OPERATION LIFELINE")


func start_witness_debrief_call(false_flag_proven: bool, summary_text: String, muted: bool = false) -> void:
	_witness_mode = true
	_witness_false_flag_proven = false_flag_proven
	_lifeline_mode = false
	_glaive_mode = false
	_starfall_mode = false
	_ghost_trail_mode = false
	_intel_captured = false_flag_proven
	_muted = muted
	_summary_label.text = summary_text
	if _header_sub_label != null:
		_header_sub_label.text = "INCOMING QUANTUM COMM  ·  REPUBLIC HOME FLEET COMMAND"
	if _header_title_label != null:
		_header_title_label.text = (
			"SOVEREIGN WITNESS — DECISIVE VICTORY (FALSE FLAG PROVEN)"
			if false_flag_proven
			else "SOVEREIGN WITNESS — MISSION ACCOMPLISHED (VIP ESCAPED)"
		)
		_header_title_label.add_theme_color_override("font_color", COLOR_CALEDON)
	if _replay_btn != null:
		_replay_btn.text = "REPLAY M05"
	if _intel_badge_label != null:
		_intel_badge_label.text = (
			"USFN HERALD ESCAPED · CAPTURED VAELOR NAV-CORES PROVE FALSE FLAG (+3 USFN WILL)"
			if false_flag_proven
			else "USFN HERALD ESCAPED · FEDERAL WITNESSES REFUTE FALSE FLAG (+2 USFN WILL)"
		)
		_intel_badge_label.add_theme_color_override("font_color", COLOR_GOLD if false_flag_proven else COLOR_CALEDON)
	if _feed_overlay != null:
		_feed_overlay.relay_live_text = "LIVE QUANTUM RELAY  ·  HOME FLEET COMMAND / NEW GENEVA"
		_feed_overlay.relay_end_text = "TRANSMISSION ENDED  ·  DIPLOMATIC WITNESS REPORT LOGGED"
		_feed_overlay.channel_text = "HOME FLEET // WITNESS"
		_feed_overlay.speaker_line_1 = "FLEET ADMIRAL ALISTAIR VANCE"
		_feed_overlay.speaker_line_2 = "CINC REPUBLIC HOME FLEET  (RANS)"
	_load_portrait("res://assets/portraits/admiral_vance.jpg")

	if _stream_m05_victory == null and (ResourceLoader.exists(VIDEO_M05_VICTORY_PATH) or FileAccess.file_exists(ProjectSettings.globalize_path(VIDEO_M05_VICTORY_PATH))):
		_stream_m05_victory = VideoStreamTheora.new()
		_stream_m05_victory.file = VIDEO_M05_VICTORY_PATH

	_start_stream(_stream_m05_victory, "INCOMING HOME FLEET DEBRIEF — SOVEREIGN WITNESS")


func start_twilight_debrief_call(tender_boarded: bool, summary_text: String, muted: bool = false) -> void:
	_broken_forge_mode = false
	_twilight_mode = true
	_twilight_tender_boarded = tender_boarded
	_witness_mode = false
	_lifeline_mode = false
	_glaive_mode = false
	_starfall_mode = false
	_ghost_trail_mode = false
	_intel_captured = tender_boarded
	_muted = muted
	_summary_label.text = summary_text
	if _header_sub_label != null:
		_header_sub_label.text = "INCOMING ORBITAL COMM  ·  ASHFALL PLANETARY GOVERNMENT (CINDER I)"
	if _header_title_label != null:
		_header_title_label.text = (
			"TWILIGHT ENVOY — DECISIVE VICTORY (VAELOR ARMS EXPOSED)"
			if tender_boarded
			else "TWILIGHT ENVOY — CINDER ALLIANCE SIGNED"
		)
		_header_title_label.add_theme_color_override("font_color", COLOR_CALEDON)
	if _replay_btn != null:
		_replay_btn.text = "REPLAY M06"
	if _intel_badge_label != null:
		_intel_badge_label.text = (
			"RANS MERCURY IN ORBIT · FURNACE QUEEN BOARDED (+1 RANS EW, +1 RANS WILL, +1 TDF WILL)"
			if tender_boarded
			else "RANS MERCURY IN ORBIT · FURNACE QUEEN NEUTRALIZED (+1 RANS EW, +1 RANS WILL)"
		)
		_intel_badge_label.add_theme_color_override("font_color", COLOR_GOLD if tender_boarded else COLOR_CALEDON)
	if _feed_overlay != null:
		_feed_overlay.relay_live_text = "ORBITAL RELAY  ·  ASHFALL GOVERNOR'S TOWER (CINDER I)"
		_feed_overlay.relay_end_text = "TRANSMISSION ENDED  ·  CINDER–ALCYONE ACCORD SIGNED"
		_feed_overlay.channel_text = "ASHFALL // DIPLOMATIC"
		_feed_overlay.speaker_line_1 = "GOVERNOR TAREK SOLIS"
		_feed_overlay.speaker_line_2 = "ELECTED PLANETARY GOVERNOR  ·  CINDER I (ASHFALL)"
	_load_portrait("res://assets/portraits/governor_solis.jpg")
	if _stream_m06_victory == null and (ResourceLoader.exists(VIDEO_M06_VICTORY_PATH) or FileAccess.file_exists(ProjectSettings.globalize_path(VIDEO_M06_VICTORY_PATH))):
		_stream_m06_victory = VideoStreamTheora.new()
		_stream_m06_victory.file = VIDEO_M06_VICTORY_PATH
	_start_stream(_stream_m06_victory, "INCOMING ORBITAL HAIL — GOVERNOR TAREK SOLIS (ASHFALL)")


func start_broken_forge_debrief_call(heavy_retribution: bool, raiders_neutralized: int, summary_text: String, muted: bool = false) -> void:
	_broken_forge_mode = true
	_broken_forge_heavy = heavy_retribution
	_broken_forge_kills = raiders_neutralized
	_twilight_mode = false
	_witness_mode = false
	_lifeline_mode = false
	_glaive_mode = false
	_starfall_mode = false
	_ghost_trail_mode = false
	_intel_captured = false
	_muted = muted
	_summary_label.text = summary_text
	if _header_sub_label != null:
		_header_sub_label.text = "ENCRYPTED HIGHGATE DEBRIEF  ·  FLEET ADMIRAL ALISTAIR VANCE (RANS)"
	if _header_title_label != null:
		_header_title_label.text = (
			"BROKEN FORGE — BITTER VICTORY (HEAVY RETRIBUTION)"
			if heavy_retribution
			else "BROKEN FORGE — PYRRHIC VICTORY (VESPERA FACTORIES LOST)"
		)
		_header_title_label.add_theme_color_override("font_color", COLOR_GOLD if heavy_retribution else Color(0.98, 0.42, 0.34))
	if _replay_btn != null:
		_replay_btn.text = "REPLAY M07"
	if _intel_badge_label != null:
		_intel_badge_label.text = (
			"FACTORIES LOST (-2 RANS IND) · %d/7 RAIDERS NEUTRALIZED (-1 RANS WILL, -1 VHN WILL)" % raiders_neutralized
			if heavy_retribution
			else "FACTORIES LOST (-2 RANS IND, -2 RANS WILL) · %d/7 RAIDERS NEUTRALIZED — ALCYONE ON THE BRINK" % raiders_neutralized
		)
		_intel_badge_label.add_theme_color_override("font_color", COLOR_GOLD if heavy_retribution else Color(0.98, 0.42, 0.34))
	if _feed_overlay != null:
		_feed_overlay.relay_live_text = "ENCRYPTED SUBSPACE  ·  HIGHGATE COMMAND (ALCYONE)"
		_feed_overlay.relay_end_text = "TRANSMISSION ENDED  ·  VESPERA INDUSTRIAL LOSS CONFIRMED"
		_feed_overlay.channel_text = "HIGHGATE // CRISIS"
		_feed_overlay.speaker_line_1 = "FLEET ADMIRAL ALISTAIR VANCE"
		_feed_overlay.speaker_line_2 = "CINC REPUBLIC HOME FLEET  ·  ALCYONE"
	_load_portrait("res://assets/portraits/admiral_vance.jpg")
	if _stream_m07_victory == null and (ResourceLoader.exists(VIDEO_M07_VICTORY_PATH) or FileAccess.file_exists(ProjectSettings.globalize_path(VIDEO_M07_VICTORY_PATH))):
		_stream_m07_victory = VideoStreamTheora.new()
		_stream_m07_victory.file = VIDEO_M07_VICTORY_PATH
	_start_stream(_stream_m07_victory, "INCOMING HIGHGATE DEBRIEF — FLEET ADMIRAL ALISTAIR VANCE")


func start_new_geneva_debrief_call(decisive: bool, tf144_losses: int, summary_text: String, muted: bool = false) -> void:
	_new_geneva_mode = true
	_broken_forge_mode = false
	_twilight_mode = false
	_witness_mode = false
	_lifeline_mode = false
	_glaive_mode = false
	_starfall_mode = false
	_ghost_trail_mode = false
	_intel_captured = false
	_muted = muted
	_summary_label.text = summary_text
	if _header_sub_label != null:
		_header_sub_label.text = "ENCRYPTED HIGHGATE DEBRIEF  ·  FLEET ADMIRAL ALISTAIR VANCE (RANS)"
	if _header_title_label != null:
		_header_title_label.text = (
			"THE DEFENSE OF NEW GENEVA — DECISIVE VICTORY"
			if decisive
			else "THE DEFENSE OF NEW GENEVA — COSTLY VICTORY"
		)
		_header_title_label.add_theme_color_override("font_color", COLOR_GOLD if decisive else Color(0.95, 0.78, 0.34))
	if _replay_btn != null:
		_replay_btn.text = "REPLAY M08"
	if _intel_badge_label != null:
		_intel_badge_label.text = (
			"NEW GENEVA HELD · VAELOR ENCIRCLEMENT BROKEN · TF 14.4 INTACT (%d/5 LOST)" % tf144_losses
			if decisive
			else "NEW GENEVA SAVED · HEAVY TF 14.4 LOSSES (%d/5 LOST) · SUPPLY CORRIDOR OPEN" % tf144_losses
		)
		_intel_badge_label.add_theme_color_override("font_color", COLOR_GOLD if decisive else Color(0.95, 0.78, 0.34))
	if _feed_overlay != null:
		_feed_overlay.relay_live_text = "ENCRYPTED SUBSPACE  ·  HIGHGATE COMMAND (ALCYONE)"
		_feed_overlay.relay_end_text = "TRANSMISSION ENDED  ·  NEW GENEVA SUPPLY LIFELINE SECURED"
		_feed_overlay.channel_text = "HIGHGATE // VICTORY"
		_feed_overlay.speaker_line_1 = "FLEET ADMIRAL ALISTAIR VANCE"
		_feed_overlay.speaker_line_2 = "CINC REPUBLIC HOME FLEET  ·  ALCYONE"
	_load_portrait("res://assets/portraits/admiral_vance.jpg")
	if _stream_m08_victory == null and (ResourceLoader.exists(VIDEO_M08_VICTORY_PATH) or FileAccess.file_exists(ProjectSettings.globalize_path(VIDEO_M08_VICTORY_PATH))):
		_stream_m08_victory = VideoStreamTheora.new()
		_stream_m08_victory.file = VIDEO_M08_VICTORY_PATH
	_start_stream(_stream_m08_victory, "INCOMING HIGHGATE DEBRIEF — FLEET ADMIRAL ALISTAIR VANCE")


func start_phoenix_debrief_call(decisive: bool, station_captured: bool, lhas_survived: int, summary_text: String, muted: bool = false) -> void:
	_new_geneva_mode = false
	_broken_forge_mode = false
	_twilight_mode = false
	_witness_mode = false
	_lifeline_mode = false
	_glaive_mode = false
	_starfall_mode = false
	_ghost_trail_mode = false
	_intel_captured = false
	_muted = muted
	_summary_label.text = summary_text
	if _header_sub_label != null:
		_header_sub_label.text = "ASHFALL SURFACE COMMAND  ·  MAJ. GEN. ELENA MORALES (1ST RMEF)"
	if _header_title_label != null:
		_header_title_label.text = (
			"OPERATION PHOENIX — CINDER LIBERATED (DECISIVE VICTORY)"
			if decisive
			else "OPERATION PHOENIX — ASHFALL BEACHHEAD SECURED"
		)
		_header_title_label.add_theme_color_override("font_color", COLOR_GOLD if decisive else Color(0.95, 0.78, 0.34))
	if _replay_btn != null:
		_replay_btn.text = "REPLAY M09"
	if _intel_badge_label != null:
		_intel_badge_label.text = (
			"ODP CALDERA WATCH CAPTURED · %d/2 MARINE CARRIERS INTACT · SUPERCONDUCTORS RESTORED" % lhas_survived
			if decisive
			else "MARINE BEACHHEAD ESTABLISHED · %d/2 LHAs SURVIVED · STATION %s" % [lhas_survived, "CAPTURED" if station_captured else "DESTROYED"]
		)
		_intel_badge_label.add_theme_color_override("font_color", COLOR_GOLD if decisive else Color(0.95, 0.78, 0.34))
	if _feed_overlay != null:
		_feed_overlay.relay_live_text = "ORBITAL RELAY  ·  CALDERA CITY LZ (ASHFALL)"
		_feed_overlay.relay_end_text = "TRANSMISSION ENDED  ·  1ST RMEF HOLDS CINDER I"
		_feed_overlay.channel_text = "PHOENIX // VICTORY"
		_feed_overlay.speaker_line_1 = "MAJ. GEN. ELENA MORALES"
		_feed_overlay.speaker_line_2 = "1ST REPUBLIC MARINE EXPEDITIONARY FORCE  ·  ASHFALL"
	_load_portrait("res://assets/portraits/elena_morales.jpg")
	if _stream_m09_victory == null and (ResourceLoader.exists(VIDEO_M09_VICTORY_PATH) or FileAccess.file_exists(ProjectSettings.globalize_path(VIDEO_M09_VICTORY_PATH))):
		_stream_m09_victory = VideoStreamTheora.new()
		_stream_m09_victory.file = VIDEO_M09_VICTORY_PATH
	_start_stream(_stream_m09_victory, "INCOMING SURFACE DEBRIEF — MAJ. GEN. ELENA MORALES")


func _start_stream(active_stream: VideoStreamTheora, status_txt: String) -> void:
	_has_video = active_stream != null
	if _feed_overlay != null:
		_feed_overlay.transmission_ended = false
		_feed_overlay.speaking = false
	visible = true
	move_to_front()

	var cues: Array[Dictionary] = _active_cues()
	if _has_video and is_instance_valid(_video_player):
		_video_player.stop()
		_video_player.stream = active_stream
		_video_player.bus = "Master"
		_video_player.volume_db = -80.0 if _muted else 1.5
		_portrait_rect.visible = false
		_video_player.visible = true
		_video_start_delay = 0.0
		_speaking = true
		_status_label.text = status_txt
		_status_label.add_theme_color_override("font_color", COLOR_GOLD)
		_subtitle_label.text = cues[0]["sub"]
		call_deferred("_begin_video_playback")
	else:
		_portrait_rect.visible = true
		_video_player.visible = false
		_speaking = false
		_subtitle_label.text = cues[0]["sub"] + "\n" + cues[1]["sub"]
		_status_label.text = status_txt


func _begin_video_playback() -> void:
	if not visible or not _has_video or not is_instance_valid(_video_player):
		return
	if not DisplayServer.get_name().to_lower().contains("headless"):
		_video_player.play()
		print("[CALEDON_VICTORY] playing=", _video_player.is_playing(), " intel=", _intel_captured)


func stop_call() -> void:
	_speaking = false
	_video_start_delay = 0.0
	if is_instance_valid(_video_player):
		_video_player.stop()
	visible = false


func _on_video_finished() -> void:
	_speaking = false
	if _feed_overlay != null:
		_feed_overlay.transmission_ended = true
		_feed_overlay.speaking = false
	_status_label.text = (
		"TRANSMISSION COMPLETE — SOVEREIGN WITNESS ACCOMPLISHED!"
		if _witness_mode
		else (
			("TRANSMISSION COMPLETE — OPERATION LIFELINE ACCOMPLISHED!" if _lifeline_victory else "TRANSMISSION COMPLETE — PARTIAL CONVOY DELIVERED.")
			if _lifeline_mode
			else (
				("TRANSMISSION COMPLETE — OPERATION GLAIVE ACCOMPLISHED!" if _glaive_victory else "TRANSMISSION COMPLETE — TASK FORCE EXTRACTED.")
				if _glaive_mode
				else (
					("TRANSMISSION COMPLETE — OPERATION STARFALL ACCOMPLISHED!" if _starfall_victory else "TRANSMISSION COMPLETE — TASK GROUP EXTRACTED.")
					if _starfall_mode
					else "TRANSMISSION COMPLETE — MISSION 01 ACCOMPLISHED!"
				)
			)
		)
	)
	_status_label.add_theme_color_override("font_color", COLOR_CALEDON)


func _process(delta: float) -> void:
	if not visible:
		return
	_elapsed += delta

	if _video_start_delay > 0.0:
		_video_start_delay -= minf(delta, 0.05)
		if _video_start_delay <= 0.0 and _has_video and is_instance_valid(_video_player):
			_portrait_rect.visible = false
			_video_player.visible = true
			if not DisplayServer.get_name().to_lower().contains("headless"):
				_video_player.stop()
				_video_player.play()
			_speaking = true
			_status_label.text = "INCOMING DIPLOMATIC COMM — CALEDON PRIME"
			_status_label.add_theme_color_override("font_color", COLOR_GOLD)
			var cues: Array[Dictionary] = CUES_INTEL if _intel_captured else CUES_UNID
			_subtitle_label.text = cues[0]["sub"]

	var video_playing: bool = _has_video and is_instance_valid(_video_player) and _video_player.is_playing()
	var target_level: float = 0.0
	if video_playing:
		var peak_db: float = maxf(
			AudioServer.get_bus_peak_volume_left_db(0, 0),
			AudioServer.get_bus_peak_volume_right_db(0, 0)
		)
		target_level = clampf((peak_db + 42.0) / 34.0, 0.0, 1.0)
	_speech_level = lerpf(_speech_level, target_level, minf(1.0, delta * 26.0))

	if video_playing:
		var vt: float = _video_player.stream_position
		var cues: Array[Dictionary] = _active_cues()
		var active_cue: Dictionary = cues[0]
		for cue in cues:
			if vt >= float(cue["t"]):
				active_cue = cue
		var active_sub: String = str(active_cue["sub"])
		if _subtitle_label.text != active_sub:
			_subtitle_label.text = active_sub
		if _feed_overlay != null and active_cue.has("speaker_1"):
			_feed_overlay.speaker_line_1 = str(active_cue["speaker_1"])
			_feed_overlay.speaker_line_2 = str(active_cue.get("speaker_2", ""))

	if is_instance_valid(_feed_overlay):
		_feed_overlay.elapsed = _elapsed
		_feed_overlay.speaking = _speaking
		_feed_overlay.speech_level = _speech_level
		_feed_overlay.queue_redraw()


func _load_portrait(res_path: String = "res://assets/portraits/caledon_welcome.jpg") -> void:
	if not is_instance_valid(_portrait_rect):
		return
	if ResourceLoader.exists(res_path):
		var tex: Resource = ResourceLoader.load(res_path)
		if tex is Texture2D:
			_portrait_rect.texture = tex as Texture2D
			return
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img: Image = Image.new()
		if img.load(abs_path) == OK:
			_portrait_rect.texture = ImageTexture.create_from_image(img)


func _make_style(fill: Color, edge: Color, radius: int = 8, pad: int = 12) -> StyleBoxFlat:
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
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", COLOR_TEXT)
	b.add_theme_stylebox_override("normal", _make_style(Color(0.05, 0.10, 0.12), accent, 6, 8))
	b.add_theme_stylebox_override("hover", _make_style(Color(0.08, 0.16, 0.18), accent.lightened(0.2), 6, 8))
	b.add_theme_stylebox_override("pressed", _make_style(Color(0.11, 0.22, 0.24), accent, 6, 8))
	return b


func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = COLOR_BACKDROP
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(990.0, 565.0)
	card.add_theme_stylebox_override("panel", _make_style(COLOR_PANEL, COLOR_EDGE, 10, 16))
	center.add_child(card)

	var root_col: VBoxContainer = VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 12)
	card.add_child(root_col)

	var hdr: HBoxContainer = HBoxContainer.new()
	var hdr_left: VBoxContainer = VBoxContainer.new()
	hdr_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_left.add_theme_constant_override("separation", 2)
	_header_sub_label = _make_label("INCOMING DIPLOMATIC COMM  ·  CALEDON PRIME ORBIT", 11, COLOR_CALEDON)
	hdr_left.add_child(_header_sub_label)
	_header_title_label = _make_label("MISSION 01 VICTORY — WELCOME TO CALEDON PRIME", 18, COLOR_TEXT)
	hdr_left.add_child(_header_title_label)
	hdr.add_child(hdr_left)

	var badge: PanelContainer = PanelContainer.new()
	badge.add_theme_stylebox_override("panel", _make_style(Color(0.04, 0.16, 0.12, 0.92), COLOR_CALEDON, 5, 8))
	_intel_badge_label = _make_label("DIPLOMATIC ACCORD SECURED", 10, COLOR_GOLD)
	badge.add_child(_intel_badge_label)
	hdr.add_child(badge)
	root_col.add_child(hdr)

	root_col.add_child(HSeparator.new())

	var body: HBoxContainer = HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_col.add_child(body)

	var left_col: VBoxContainer = VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.45
	left_col.add_theme_constant_override("separation", 8)
	body.add_child(left_col)

	var monitor_frame: PanelContainer = PanelContainer.new()
	monitor_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	monitor_frame.add_theme_stylebox_override("panel", _make_style(Color(0.01, 0.025, 0.035), COLOR_CALEDON, 6, 3))
	left_col.add_child(monitor_frame)

	var clip_box: Control = Control.new()
	clip_box.clip_contents = true
	clip_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	monitor_frame.add_child(clip_box)

	_portrait_rect = TextureRect.new()
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_box.add_child(_portrait_rect)

	var video_aspect: AspectRatioContainer = AspectRatioContainer.new()
	video_aspect.ratio = 16.0 / 9.0
	video_aspect.stretch_mode = AspectRatioContainer.STRETCH_COVER
	video_aspect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_box.add_child(video_aspect)

	_video_player = VideoStreamPlayer.new()
	_video_player.expand = true
	_video_player.buffering_msec = 500
	_video_player.visible = false
	_video_player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_video_player.finished.connect(_on_video_finished)
	video_aspect.add_child(_video_player)

	_feed_overlay = CaledonFeedOverlay.new()
	_feed_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_box.add_child(_feed_overlay)

	var sub_panel: PanelContainer = PanelContainer.new()
	sub_panel.custom_minimum_size.y = 74.0
	sub_panel.add_theme_stylebox_override("panel", _make_style(Color(0.02, 0.04, 0.055), COLOR_EDGE, 6, 10))
	left_col.add_child(sub_panel)
	_subtitle_label = _make_label("", 11, COLOR_TEXT, true)
	sub_panel.add_child(_subtitle_label)

	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 1.0
	right_panel.add_theme_stylebox_override("panel", _make_style(Color(0.025, 0.05, 0.072), COLOR_EDGE, 6, 12))
	body.add_child(right_panel)

	var rscroll: ScrollContainer = ScrollContainer.new()
	rscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rscroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_child(rscroll)

	var rcol: VBoxContainer = VBoxContainer.new()
	rcol.add_theme_constant_override("separation", 8)
	rcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rscroll.add_child(rcol)

	rcol.add_child(_make_label("AFTER-ACTION DEBRIEFING", 11, COLOR_CALEDON))
	_summary_label = _make_label("", 11, COLOR_TEXT, true)
	rcol.add_child(_summary_label)

	var frow: HBoxContainer = HBoxContainer.new()
	frow.add_theme_constant_override("separation", 10)
	root_col.add_child(frow)

	_status_label = _make_label("CONNECTING...", 11, COLOR_CALEDON)
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frow.add_child(_status_label)

	var replay_comm_btn: Button = _make_button("REPLAY COMM", COLOR_GHOST)
	replay_comm_btn.custom_minimum_size = Vector2(122.0, 38.0)
	replay_comm_btn.pressed.connect(
		func() -> void:
			if _lifeline_mode:
				start_lifeline_debrief_call(_lifeline_victory, _lifeline_saved, _summary_label.text, _muted)
			elif _glaive_mode:
				start_glaive_debrief_call(_glaive_victory, _summary_label.text, _muted)
			elif _ghost_trail_mode:
				start_ghost_trail_debrief_call(_ghost_trail_full_victory, _summary_label.text, _muted)
			elif _starfall_mode:
				start_starfall_debrief_call(_starfall_victory, _summary_label.text, _muted)
			else:
				start_victory_call(_intel_captured, _summary_label.text, _muted)
	)
	frow.add_child(replay_comm_btn)

	var inspect_btn: Button = _make_button("INSPECT", COLOR_MUTED)
	inspect_btn.custom_minimum_size = Vector2(94.0, 38.0)
	inspect_btn.pressed.connect(
		func() -> void:
			stop_call()
			inspect_requested.emit()
	)
	frow.add_child(inspect_btn)

	_replay_btn = _make_button("REPLAY M01", COLOR_MUTED)
	_replay_btn.custom_minimum_size = Vector2(114.0, 38.0)
	_replay_btn.pressed.connect(
		func() -> void:
			stop_call()
			replay_requested.emit()
	)
	frow.add_child(_replay_btn)

	var sector_btn: Button = _make_button("PROCEED TO SECTOR MAP →", COLOR_CALEDON)
	sector_btn.custom_minimum_size = Vector2(205.0, 38.0)
	sector_btn.pressed.connect(
		func() -> void:
			stop_call()
			sector_map_requested.emit()
	)
	frow.add_child(sector_btn)
