class_name SubspaceBriefingModal
extends Control

signal command_assumed

const COLOR_BACKDROP: Color = Color(0.015, 0.025, 0.042, 0.92)
const COLOR_PANEL: Color = Color(0.042, 0.072, 0.112, 0.98)
const COLOR_EDGE: Color = Color(0.20, 0.42, 0.58, 0.95)
const COLOR_TEXT: Color = Color(0.90, 0.95, 0.99)
const COLOR_MUTED: Color = Color(0.56, 0.70, 0.80)
const COLOR_GHOST: Color = Color(0.32, 0.86, 1.0)
const COLOR_GOLD: Color = Color(1.0, 0.82, 0.36)
const COLOR_ALERT: Color = Color(0.96, 0.34, 0.32)
const COLOR_FRIENDLY: Color = Color(0.32, 0.92, 0.68)

const BRIEFING_SEGMENTS: Array[Dictionary] = [
	{
		"clip": "briefing_m01_01",
		"sub": "\"Captain. Before Task Group 14.2 crosses the Caledon hyper-limit, this transmission is strictly eyes-only — purge it from your bridge buffer the moment we sign off.\""
	},
	{
		"clip": "briefing_m01_02",
		"sub": "\"Officially, RANS Warspite is conducting a routine trade courtesy call to Caledon Prime.\""
	},
	{
		"clip": "briefing_m01_03",
		"sub": "\"In reality, you are carrying Special Envoy Elena Rostova to sign a covert Mutual Defense and Sensor-Sharing Accord with the Caledon Parliament.\""
	},
	{
		"clip": "briefing_m01_04",
		"sub": "\"Intelligence confirms Vaelor expansionists have been probing the Northern Junction. If they learn Rostova is aboard before you make orbit, they will move to stop you — quietly, and without flags.\""
	},
	{
		"clip": "briefing_m01_05",
		"sub": "\"Keep your sidewalls ready, protect the envoy, and get Warspite into Caledon Prime parking orbit. Vance out.\""
	}
]

const BRIEFING_SEGMENTS_M03: Array[Dictionary] = [
	{
		"clip": "briefing_m03_01",
		"portrait": "admiral_vance",
		"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
		"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
		"sub": "[ADM. VANCE] \"Commander. We have taken heavy losses in Veridian, and Republic forces have been forced to abandon the system. Alcyone has filed a formal pledge for intervention with the United Star Federation over Vaelor's unlawful breach of the armistice.\""
	},
	{
		"clip": "briefing_m03_02",
		"portrait": "admiral_vance",
		"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
		"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
		"sub": "[ADM. VANCE] \"Predictably, Vaelor claims to the USF that Alcyone abused its power in Veridian and forced them to intervene. Utter nonsense — but we all know how slowly the mills of the USF grind. No outside help is coming anytime soon.\""
	},
	{
		"clip": "briefing_m03_03",
		"portrait": "clara_thorne",
		"speaker_1": "COMMANDER CLARA THORNE",
		"speaker_2": "REPUBLIC NAVAL INTELLIGENCE  (RNI)",
		"sub": "[CMDR. THORNE] \"Intelligence from Veridian survivors confirms the Hegemony has fielded a new two-stage strike missile that vastly outreaches our Starlances. Against our current armament, their battlecruisers are nearly invulnerable.\""
	},
	{
		"clip": "briefing_m03_04",
		"portrait": "dr_lindqvist",
		"speaker_1": "DR. HENRIK LINDQVIST",
		"speaker_2": "ALCYONE NAVY R&D DIRECTORATE  (BUWEAPS)",
		"sub": "[DR. LINDQVIST] \"Navy R&D has been secretly working on a two-stage strike missile. Given the crisis, we cobbled everything together to build prototypes of the Glaive. At 10.2 lm, we believe it will match and edge out the Hegemony's new weapon.\""
	},
	{
		"clip": "briefing_m03_05",
		"portrait": "admiral_vance",
		"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
		"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
		"sub": "[ADM. VANCE] \"We only produced enough Glaives for two light battlecruisers and four destroyers. Task Group 14.2 will join RANS Valiant, Defiant, and Halcyon in Vespera to load your prototypes.\""
	},
	{
		"clip": "briefing_m03_06",
		"portrait": "clara_thorne",
		"speaker_1": "COMMANDER CLARA THORNE",
		"speaker_2": "REPUBLIC NAVAL INTELLIGENCE  (RNI)",
		"sub": "[CMDR. THORNE] \"Vaelor is building an orbital defense fortress at Veridian's New Geneva jump gate, guarded by a task force of unknown size. Infiltrate via hyperspace, destroy the construction, take out as many escorts as you can, and hyper out before the Veridian main fleet intercepts you.\""
	}
]

const VIDEO_BRIEFING_PATH: String = "res://assets/video/briefing_m01.ogv"
const VIDEO_BRIEFING_PATH_M02A: String = "res://assets/video/briefing_m02a.ogv"

const VIDEO_SUBTITLE_CUES: Array[Dictionary] = [
	{"t": 0.0, "sub": "\"Captain, this is eyes-only. Officially, Warspite is making a courtesy call to Caledon Prime.\""},
	{"t": 8.5, "sub": "\"In reality, you carry Envoy Elena Rostova to sign a covert defense accord.\""},
	{"t": 15.0, "sub": "\"Since taking Oakhaven, Vaelor wants the Northern Junction.\""},
	{"t": 18.2, "sub": "\"This accord shuts them out. Expect unflagged raiders — they dare not provoke Concordia.\""},
	{"t": 22.8, "sub": "\"Vance out.\""}
]

const VIDEO_SUBTITLE_CUES_M02A: Array[Dictionary] = [
	{"t": 0.0, "sub": "[ADM. VANCE] \"Commander. The nav-cores your Marines pulled from those raiders exposed Vaelor's hidden logistics hub in Tarsis Reach.\""},
	{"t": 8.5, "sub": "[ADM. VANCE] \"High Command has authorized Operation Starfall. Commander Thorne—brief them.\""},
	{"t": 15.0, "sub": "[CMDR. THORNE] \"Anvil Station arms Vaelor's raiders.\""},
	{"t": 18.0, "sub": "[CMDR. THORNE] \"Use Spectre to spoof their pickets, strike Anvil before Hammerfall wakes, and hyper out.\""}
]

var mission_id: String = "mission_01"

var _portrait_rect: TextureRect
var _video_player: VideoStreamPlayer
var _has_video_briefing: bool = false
var _video_start_delay: float = 0.0
var _tex_closed: Texture2D
var _tex_mid: Texture2D
var _tex_open: Texture2D
var _tex_blink: Texture2D
var _portrait_sets: Dictionary = {}
var _feed_overlay: SubspaceFeedOverlay
var _subtitle_label: Label
var _status_label: Label
var _replay_button: Button
var _begin_button: Button
var _voice_player: AudioStreamPlayer
var _comm_bus_idx: int = -1
var _speech_level: float = 0.0
var _blink_timer: float = 3.2
var _blink_duration: float = 0.0
var _viseme_hold: float = 0.0
var _segment_index: int = -1
var _segment_pause_timer: float = 0.0
var _speaking: bool = false
var _elapsed: float = 0.0
var _muted: bool = false
var _clip_cache: Dictionary = {}


class SubspaceFeedOverlay extends Control:
	var elapsed: float = 0.0
	var speaking: bool = false
	var speech_level: float = 0.0
	var transmission_ended: bool = false
	var speaker_line_1: String = "FLEET ADMIRAL ALISTAIR VANCE"
	var speaker_line_2: String = "CINC REPUBLIC HOME FLEET  (RANS)"

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		var w: float = size.x
		var h: float = size.y
		if w <= 2.0 or h <= 2.0:
			return

		# Subtle horizontal CRT / subspace scanlines
		var y: float = 0.0
		while y < h:
			draw_line(Vector2(0.0, y), Vector2(w, y), Color(0.0, 0.08, 0.14, 0.18), 1.0)
			y += 3.0

		# Slow cyan holo-refresh bar
		var scan_y: float = fmod(elapsed * 52.0, h + 40.0) - 20.0
		draw_rect(Rect2(0.0, scan_y, w, 14.0), Color(0.28, 0.84, 1.0, 0.06), true)

		# Occasional brief quantum-relay glitch line
		var glitch_phase: float = fmod(elapsed, 5.3)
		if glitch_phase > 5.16 and not transmission_ended:
			var gy: float = fmod(elapsed * 217.0, h * 0.8) + h * 0.1
			draw_rect(Rect2(0.0, gy, w, 4.0), Color(0.45, 0.92, 1.0, 0.22), true)

		# Dark vignette strips top & bottom for crisp telemetry legibility
		draw_rect(Rect2(0.0, 0.0, w, 30.0), Color(0.01, 0.02, 0.04, 0.72), true)
		draw_rect(Rect2(0.0, h - 42.0, w, 42.0), Color(0.01, 0.02, 0.04, 0.78), true)

		# Corner tactical brackets
		var b_col: Color = Color(0.32, 0.86, 1.0, 0.70)
		var bl: float = 16.0
		draw_line(Vector2(6, 6), Vector2(6 + bl, 6), b_col, 1.8)
		draw_line(Vector2(6, 6), Vector2(6, 6 + bl), b_col, 1.8)
		draw_line(Vector2(w - 6, 6), Vector2(w - 6 - bl, 6), b_col, 1.8)
		draw_line(Vector2(w - 6, 6), Vector2(w - 6, 6 + bl), b_col, 1.8)
		draw_line(Vector2(6, h - 6), Vector2(6 + bl, h - 6), b_col, 1.8)
		draw_line(Vector2(6, h - 6), Vector2(6, h - 6 - bl), b_col, 1.8)
		draw_line(Vector2(w - 6, h - 6), Vector2(w - 6 - bl, h - 6), b_col, 1.8)
		draw_line(Vector2(w - 6, h - 6), Vector2(w - 6, h - 6 - bl), b_col, 1.8)

		# Top-left live relay indicator
		var blink: bool = fmod(elapsed, 1.1) < 0.65
		var dot_col: Color = Color(0.45, 0.55, 0.62) if transmission_ended else (Color(0.96, 0.28, 0.26) if blink else Color(0.42, 0.12, 0.12))
		draw_circle(Vector2(20.0, 15.0), 4.2, dot_col)
		var relay_txt: String = "SIGNAL TERMINATED  ·  BUFFER PURGED" if transmission_ended else "LIVE QUANTUM RELAY  ·  ALCYONE HIGHGATE"
		draw_string(font, Vector2(30.0, 19.0), relay_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.76, 0.90, 0.98))

		# Top-right EYES ONLY classification tag
		draw_string(
			font,
			Vector2(w - 192.0, 19.0),
			"EYES ONLY // STARLIGHT-OMEGA",
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			10,
			Color(0.98, 0.42, 0.38, 0.92)
		)

		# Bottom-left 18-bar live audio waveform equalizer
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
			var wcol: Color = Color(0.32, 0.88, 1.0, 0.85) if speaking else Color(0.32, 0.54, 0.66, 0.45)
			draw_rect(Rect2(bar_x + float(i) * 6.0, bar_base_y - bh, 4.0, bh), wcol, true)

		# Bottom-right speaker nameplate
		draw_string(
			font,
			Vector2(w - 296.0, h - 22.0),
			speaker_line_1,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			11,
			Color(1.0, 0.86, 0.48)
		)
		draw_string(
			font,
			Vector2(w - 296.0, h - 9.0),
			speaker_line_2,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			9,
			Color(0.68, 0.82, 0.92)
		)


func _init(p_mission_id: String = "mission_01") -> void:
	mission_id = p_mission_id


func _active_video_path() -> String:
	if mission_id == "mission_02a":
		return VIDEO_BRIEFING_PATH_M02A
	if mission_id == "mission_02b":
		return "res://assets/video/briefing_m02b.ogv"
	if mission_id == "mission_03":
		return "res://assets/video/briefing_m03.ogv"
	if mission_id == "mission_04":
		return "res://assets/video/briefing_m04.ogv"
	if mission_id == "mission_05":
		return "res://assets/video/briefing_m05.ogv"
	if mission_id == "mission_06":
		return "res://assets/video/briefing_m06.ogv"
	if mission_id == "mission_07":
		return "res://assets/video/briefing_m07.ogv"
	if mission_id == "mission_08":
		return "res://assets/video/briefing_m08.ogv"
	if mission_id == "mission_09":
		return "res://assets/video/briefing_m09.ogv"
	return VIDEO_BRIEFING_PATH


func _active_subtitle_cues() -> Array[Dictionary]:
	if mission_id == "mission_02a":
		return VIDEO_SUBTITLE_CUES_M02A
	if mission_id == "mission_02b":
		return [
			{"t": 0.0, "sub": "[ADM. VANCE] \"Warspite, deploy to neutral New Geneva. Strict rules of engagement—do not fire on unverified civilian or Kagura ships.\""},
			{"t": 6.5, "sub": "[CMDR. THORNE] \"Move Spectre within four light-minutes to scan each convoy, unmask the blockade runner, and force it to surrender with its nav-core intact.\""}
		]
	if mission_id == "mission_09":
		return [
			{
				"t": 0.0,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"Commodore. After Vespera burned, Parliament declared war on Vaelor, halted diplomacy, and activated our War Economy.\""
			},
			{
				"t": 10.5,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"With Dauntless and Mirage online, we strike back.\""
			},
			{
				"t": 14.8,
				"speaker_1": "MAJ. GEN. ELENA MORALES",
				"speaker_2": "1ST REPUBLIC MARINE EXPEDITIONARY FORCE (RMEF)",
				"sub": "[GEN. MORALES] \"Commodore. Major General Elena Morales, First Republic Marines. Three task forces hit Cinder from west, north, and south.\""
			},
			{
				"t": 22.8,
				"speaker_1": "MAJ. GEN. ELENA MORALES",
				"speaker_2": "1ST REPUBLIC MARINE EXPEDITIONARY FORCE (RMEF)",
				"sub": "[GEN. MORALES] \"Silence the orbital station so my Marines can breach it and land on Ashfall.\""
			}
		]
	if mission_id == "mission_08":
		return [
			{
				"t": 0.0,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"Commander. Alcyone Intelligence has intercepted the Hegemony's operational plan. They intend to seize New Geneva next—starving the Republic of supplies and forcing us into a truce while they fortify Veridian and Cinder.\""
			},
			{
				"t": 15.0,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"Under no circumstances can we let them take New Geneva. Relief forces are covering Vespera—deploy with sister Task Force 14.4 under Sovereign.\""
			},
			{
				"t": 27.0,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"Sovereign's ships carry Starlances only. Coordinate both task forces—and hold New Geneva.\""
			}
		]
	if mission_id == "mission_07":
		return [
			{
				"t": 0.0,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"Commander. We now have the enemy on our front lawn, and we are in no state to take the offensive yet.\""
			},
			{
				"t": 10.0,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"The members of the USF are fighting each other once more, and no resolution was reached. Maybe they will wake up once the Hegemony is standing in Concordia.\""
			},
			{
				"t": 21.5,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"I proposed to the Prime Minister to declare war on Vaelor for a wartime economy, though persuading Parliament will take time. Meanwhile, our scientists are making our missile salvos far more lethal.\""
			},
			{
				"t": 35.5,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"Until then, Vaelor must not touch our factories in Vespera. Take Task Force 14.2 and patrol the Barrow's Drift jump gate. Vance out.\""
			}
		]
	if mission_id == "mission_06":
		return [
			{
				"t": 0.0,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"Commander. Peace talks with Vaelor drag on while they cling to Veridian. In Cinder, Governor Tarek Solis wants a formal alliance with Alcyone.\""
			},
			{
				"t": 13.0,
				"speaker_1": "COMMANDER CLARA THORNE",
				"speaker_2": "REPUBLIC NAVAL INTELLIGENCE  (RNI)",
				"sub": "[CMDR. THORNE] \"Cinder's 4.6 light-minute hyper-limit drops you into knife-fight range. Brotherhood militants have hijacked orbital light attack craft and a tender, Furnace Queen.\""
			},
			{
				"t": 26.0,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"Escort diplomatic picket Mercury to Ashfall orbit with Warspite, Spitfire, and Gallant—armed with Glaives—and neutralize Furnace Queen. Vance out.\""
			}
		]
	if mission_id == "mission_05":
		return [
			{
				"t": 0.0,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"Commander, the United Star Federation has dispatched a fact-finding delegation from Concordia through New Geneva to investigate Veridian.\""
			},
			{
				"t": 10.0,
				"speaker_1": "COMMANDER CLARA THORNE",
				"speaker_2": "REPUBLIC NAVAL INTELLIGENCE  (RNI)",
				"sub": "[CMDR. THORNE] \"RNI intercepts indicate Vaelor plans an unflagged ambush in New Geneva to silence the investigators and frame Alcyone.\""
			},
			{
				"t": 19.0,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"The Federation refuses our escort, so police the corridor at treaty separation. If raiders strike, ensure their investigator picket reaches hyper safely. Vance out.\""
			}
		]
	if mission_id == "mission_04":
		return [
			{
				"t": 0.0,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"Commander. Caledon has agreed to supply the precision electronics our factories in Vespera need to build the Glaive.\""
			},
			{
				"t": 8.0,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"Six Talos freighters are waiting at the Caledon Jump Gate in New Geneva.\""
			},
			{
				"t": 15.0,
				"speaker_1": "COMMANDER CLARA THORNE",
				"speaker_2": "REPUBLIC NAVAL INTELLIGENCE  (RNI)",
				"sub": "[CMDR. THORNE] \"Our listening posts in New Geneva have logged suspicious gravitic ghosts along the transit corridor.\""
			},
			{
				"t": 23.0,
				"speaker_1": "COMMANDER CLARA THORNE",
				"speaker_2": "REPUBLIC NAVAL INTELLIGENCE  (RNI)",
				"sub": "[CMDR. THORNE] \"We expect Vaelor to spring a Scythe-armed battlecruiser ambush to stop those parts from reaching Vespera.\""
			},
			{
				"t": 31.0,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"Escort the convoy to the Vespera Jump Gate with Task Force 14.2. Ensure the freighters reach their target safely. Vance out.\""
			}
		]
	if mission_id == "mission_03":
		return [
			{
				"t": 0.0,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"Commander, we took heavy losses in Veridian and had to abandon the system. Alcyone has filed a pledge for intervention with the United Star Federation over the Hegemony's unlawful breach of the armistice.\""
			},
			{
				"t": 15.0,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"The Hegemony told the Federation that Alcyone abused its power in Veridian, forcing them to intervene. That is utter nonsense. Still, the mills of the Federation grind slowly.\""
			},
			{
				"t": 28.6,
				"speaker_1": "COMMANDER CLARA THORNE",
				"speaker_2": "REPUBLIC NAVAL INTELLIGENCE  (RNI)",
				"sub": "[CMDR. THORNE] \"Intelligence from Veridian survivors shows the Hegemony has a new strike missile that far outreaches ours—rendering them almost invulnerable to our current armament.\""
			},
			{
				"t": 43.2,
				"speaker_1": "DR. HENRIK LINDQVIST",
				"speaker_2": "ALCYONE NAVY R&D DIRECTORATE  (BUWEAPS)",
				"sub": "[DR. LINDQVIST] \"Dr. Henrik Lindqvist, Navy Research and Development. We were secretly building a two-stage strike missile. Given our dire situation, we cobbled everything together into prototypes called the Glaive.\""
			},
			{
				"t": 57.5,
				"speaker_1": "FLEET ADMIRAL ALISTAIR VANCE",
				"speaker_2": "CINC REPUBLIC HOME FLEET  (RANS)",
				"sub": "[ADM. VANCE] \"We only built enough Glaives for two light battlecruisers and four destroyers. Meet Valiant, Halcyon, and Defiant in Vespera to arm your task force.\""
			},
			{
				"t": 70.1,
				"speaker_1": "COMMANDER CLARA THORNE",
				"speaker_2": "REPUBLIC NAVAL INTELLIGENCE  (RNI)",
				"sub": "[CMDR. THORNE] \"The Hegemony is constructing an orbital defense at the Veridian jump gate toward New Geneva, guarded by a task force of unknown size. Infiltrate via hyperspace and emerge close to the construction site.\""
			},
			{
				"t": 85.1,
				"speaker_1": "COMMANDER CLARA THORNE",
				"speaker_2": "REPUBLIC NAVAL INTELLIGENCE  (RNI)",
				"sub": "[CMDR. THORNE] \"Destroy the construction, take out as many of the protecting task force as you can, and hyper out before the overwhelming Veridian fleet intercepts you. Prove the multistage Glaive works so we can begin mass production.\""
			}
		]
	return VIDEO_SUBTITLE_CUES


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_setup_admiral_comm_bus()
	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = "ADMIRAL_COMM" if _comm_bus_idx >= 0 else "Master"
	_voice_player.volume_db = 0.5
	_voice_player.finished.connect(_on_segment_finished)
	add_child(_voice_player)
	_load_portraits()
	_load_video_briefing()


func _load_video_briefing() -> void:
	if not is_instance_valid(_video_player):
		return
	var vpath: String = _active_video_path()
	var abs_path: String = ProjectSettings.globalize_path(vpath)
	if not ResourceLoader.exists(vpath) and not FileAccess.file_exists(abs_path):
		_has_video_briefing = false
		return
	var stream: VideoStreamTheora = VideoStreamTheora.new()
	stream.file = vpath
	_video_player.stream = stream
	_video_player.bus = "ADMIRAL_COMM" if _comm_bus_idx >= 0 else "Master"
	_has_video_briefing = true


func _setup_admiral_comm_bus() -> void:
	if DisplayServer.get_name().to_lower().contains("headless"):
		return
	_comm_bus_idx = AudioServer.get_bus_index("ADMIRAL_COMM")
	if _comm_bus_idx >= 0:
		return
	_comm_bus_idx = AudioServer.bus_count
	AudioServer.add_bus(_comm_bus_idx)
	AudioServer.set_bus_name(_comm_bus_idx, "ADMIRAL_COMM")
	AudioServer.set_bus_send(_comm_bus_idx, "Master")
	# Warm deep-baritone subspace comm bus: keeps 85 Hz-260 Hz chest resonance intact!
	var hp: AudioEffectHighPassFilter = AudioEffectHighPassFilter.new()
	hp.cutoff_hz = 85.0
	AudioServer.add_bus_effect(_comm_bus_idx, hp)
	var lp: AudioEffectLowPassFilter = AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 4400.0
	AudioServer.add_bus_effect(_comm_bus_idx, lp)
	var eq: AudioEffectEQ6 = AudioEffectEQ6.new()
	eq.set_band_gain_db(0, 3.5)
	eq.set_band_gain_db(1, 2.5)
	AudioServer.add_bus_effect(_comm_bus_idx, eq)
	var comp: AudioEffectCompressor = AudioEffectCompressor.new()
	comp.threshold = -14.0
	comp.ratio = 3.0
	AudioServer.add_bus_effect(_comm_bus_idx, comp)


func start_briefing(muted: bool = false) -> void:
	_muted = muted
	visible = true
	move_to_front()
	_segment_index = -1
	_segment_pause_timer = 0.45
	_speaking = false
	if _feed_overlay != null:
		_feed_overlay.transmission_ended = false
		_feed_overlay.speaking = false
	_status_label.text = "DECRYPTING QUANTUM SUBSPACE CARRIER..."
	_status_label.add_theme_color_override("font_color", COLOR_GHOST)
	_subtitle_label.text = "[ESTABLISHING ENCRYPTED LINK WITH HIGHGATE COMMAND, ALCYONE...]"
	if is_instance_valid(_voice_player):
		_voice_player.stop()
	if _has_video_briefing and is_instance_valid(_video_player):
		_portrait_rect.visible = true
		_video_player.visible = false
		_video_player.stop()
		_video_player.volume_db = -80.0 if _muted else 1.5
		_speaking = false
		_segment_pause_timer = 0.0
		# Brief decryption handshake lets Godot finish frame-0 startup/3D staging so initial A/V playback starts in lockstep!
		_video_start_delay = 0.95
		_status_label.text = "DECRYPTING QUANTUM SUBSPACE CARRIER..."
		_status_label.add_theme_color_override("font_color", COLOR_GHOST)
		_subtitle_label.text = "[LOCKING ENCRYPTED SUBSPACE VIDEO CARRIER...]"


func stop_briefing() -> void:
	_speaking = false
	_segment_pause_timer = 0.0
	_video_start_delay = 0.0
	if is_instance_valid(_voice_player):
		_voice_player.stop()
	if is_instance_valid(_video_player):
		_video_player.stop()
	visible = false


func _on_video_finished() -> void:
	_speaking = false
	if _feed_overlay != null:
		_feed_overlay.transmission_ended = true
		_feed_overlay.speaking = false
	_status_label.text = "TRANSMISSION COMPLETE — BUFFER PURGED. READY TO ASSUME COMMAND."
	_status_label.add_theme_color_override("font_color", COLOR_FRIENDLY)


func _process(delta: float) -> void:
	if not visible:
		return
	_elapsed += delta

	if _video_start_delay > 0.0:
		_video_start_delay -= minf(delta, 0.05)
		if _video_start_delay <= 0.0 and _has_video_briefing and is_instance_valid(_video_player):
			_portrait_rect.visible = false
			_video_player.visible = true
			if not DisplayServer.get_name().to_lower().contains("headless"):
				_video_player.stop()
				_video_player.play()
			_speaking = true
			_status_label.text = "ENCRYPTED FULL-MOTION SUBSPACE RELAY ACTIVE"
			_status_label.add_theme_color_override("font_color", COLOR_GOLD)
			_subtitle_label.text = _active_subtitle_cues()[0]["sub"]

	# Sample live audio amplitude from ADMIRAL_COMM bus to drive real-time lip-sync & waveform
	var video_playing: bool = _has_video_briefing and is_instance_valid(_video_player) and _video_player.is_playing()
	var target_level: float = 0.0
	if (video_playing or (_speaking and is_instance_valid(_voice_player) and _voice_player.playing)) and _comm_bus_idx >= 0:
		var peak_db: float = maxf(
			AudioServer.get_bus_peak_volume_left_db(_comm_bus_idx, 0),
			AudioServer.get_bus_peak_volume_right_db(_comm_bus_idx, 0)
		)
		target_level = clampf((peak_db + 42.0) / 34.0, 0.0, 1.0)
	elif _speaking:
		# Fallback syllable cadence when muted
		target_level = clampf(0.45 + 0.45 * sin(_elapsed * 14.0) * cos(_elapsed * 7.3), 0.0, 1.0)
	_speech_level = lerpf(_speech_level, target_level, minf(1.0, delta * 26.0))

	if video_playing:
		var vt: float = _video_player.stream_position
		var cues: Array[Dictionary] = _active_subtitle_cues()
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

	# Natural eye-blink cycle (every 3.0-5.0s, 0.14s blink)
	if _blink_duration > 0.0:
		_blink_duration = maxf(0.0, _blink_duration - delta)
	else:
		_blink_timer -= delta
		if _blink_timer <= 0.0:
			_blink_duration = 0.14
			_blink_timer = 3.1 + fmod(_elapsed * 1.73, 2.2)

	# Select live talking-head frame (closed / mid / open / blink)
	if is_instance_valid(_portrait_rect):
		_viseme_hold = maxf(0.0, _viseme_hold - delta)
		var desired_tex: Texture2D = _tex_closed
		if _blink_duration > 0.0 and _tex_blink != null and _speech_level < 0.28:
			desired_tex = _tex_blink
		elif _speaking:
			if _speech_level >= 0.56 and _tex_open != null:
				desired_tex = _tex_open
				_viseme_hold = 0.06
			elif (_speech_level >= 0.22 or _viseme_hold > 0.0) and _tex_mid != null:
				desired_tex = _tex_mid
		if desired_tex != null and _portrait_rect.texture != desired_tex:
			_portrait_rect.texture = desired_tex

		# Subtle living-camera micro-drift + slight authoritative head-nod synced to speech
		var nod: float = _speech_level * 2.2 * sin(_elapsed * 6.5)
		var dx: float = sin(_elapsed * 0.55) * 4.0
		var dy: float = cos(_elapsed * 0.85) * 2.5 + nod
		_portrait_rect.position = Vector2(-12.0 + dx, -8.0 + dy)

	if is_instance_valid(_feed_overlay):
		_feed_overlay.elapsed = _elapsed
		_feed_overlay.speaking = _speaking
		_feed_overlay.speech_level = _speech_level
		_feed_overlay.queue_redraw()
	if _segment_pause_timer > 0.0:
		_segment_pause_timer -= delta
		if _segment_pause_timer <= 0.0:
			_play_next_segment()


func _play_next_segment() -> void:
	_segment_index += 1
	if mission_id != "mission_01" and mission_id != "mission_03":
		var cues: Array[Dictionary] = _active_subtitle_cues()
		if _segment_index >= cues.size():
			_speaking = false
			if _feed_overlay != null:
				_feed_overlay.transmission_ended = true
			_status_label.text = "ENCRYPTED TEXT BRIEFING COMPLETE — READY TO ASSUME COMMAND."
			_status_label.add_theme_color_override("font_color", COLOR_FRIENDLY)
			return
		_subtitle_label.text = cues[_segment_index]["sub"]
		_status_label.text = "ENCRYPTED SUBSPACE DIRECTIVE  (%d / %d)" % [_segment_index + 1, cues.size()]
		_status_label.add_theme_color_override("font_color", COLOR_GOLD)
		_speaking = true
		_segment_pause_timer = 6.0
		return

	var seg_list: Array[Dictionary] = BRIEFING_SEGMENTS_M03 if mission_id == "mission_03" else BRIEFING_SEGMENTS
	if _segment_index >= seg_list.size():
		_speaking = false
		if _feed_overlay != null:
			_feed_overlay.transmission_ended = true
		_status_label.text = "TRANSMISSION COMPLETE — BUFFER PURGED. READY TO ASSUME COMMAND."
		_status_label.add_theme_color_override("font_color", COLOR_FRIENDLY)
		return

	var seg: Dictionary = seg_list[_segment_index]
	if seg.has("portrait"):
		_set_active_portrait_set(str(seg["portrait"]))
	if _feed_overlay != null and seg.has("speaker_1"):
		_feed_overlay.speaker_line_1 = str(seg["speaker_1"])
		_feed_overlay.speaker_line_2 = str(seg.get("speaker_2", ""))
	_subtitle_label.text = seg["sub"]
	_status_label.text = "ENCRYPTED BRIEFING IN PROGRESS  (%d / %d)" % [_segment_index + 1, seg_list.size()]
	_status_label.add_theme_color_override("font_color", COLOR_GOLD)

	if _muted or DisplayServer.get_name().to_lower().contains("headless"):
		_speaking = true
		_segment_pause_timer = 4.2
		return

	var stream: AudioStream = _load_voice_clip(seg["clip"])
	if stream != null:
		_voice_player.stream = stream
		_voice_player.play()
		_speaking = true
	else:
		_speaking = true
		_segment_pause_timer = 4.2


func _on_segment_finished() -> void:
	_speaking = false
	if visible:
		_segment_pause_timer = 0.42


func _load_voice_clip(clip_id: String) -> AudioStream:
	if _clip_cache.has(clip_id):
		return _clip_cache[clip_id]
	var res_path: String = "res://assets/audio/voices/%s.mp3" % clip_id
	if ResourceLoader.exists(res_path):
		var res: Resource = ResourceLoader.load(res_path)
		if res is AudioStream:
			_clip_cache[clip_id] = res
			return res as AudioStream
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(abs_path):
		return null
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(abs_path)
	if raw.is_empty():
		return null
	var mp3: AudioStreamMP3 = AudioStreamMP3.new()
	mp3.data = raw
	_clip_cache[clip_id] = mp3
	return mp3


func _load_texture_variant(base_name: String) -> Texture2D:
	for ext in ["jpg", "png", "webp"]:
		var res_path: String = "res://assets/portraits/%s.%s" % [base_name, ext]
		if ResourceLoader.exists(res_path):
			var tex: Resource = ResourceLoader.load(res_path)
			if tex is Texture2D:
				return tex as Texture2D
		var abs_path: String = ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var img: Image = Image.new()
			if img.load(abs_path) == OK:
				return ImageTexture.create_from_image(img)
	return null


func _set_active_portrait_set(base_name: String) -> void:
	if not _portrait_sets.has(base_name):
		var c_tex: Texture2D = _load_texture_variant(base_name)
		var m_tex: Texture2D = _load_texture_variant(base_name + "_mid")
		var o_tex: Texture2D = _load_texture_variant(base_name + "_open")
		var b_tex: Texture2D = _load_texture_variant(base_name + "_blink")
		_portrait_sets[base_name] = {
			"closed": c_tex,
			"mid": m_tex if m_tex != null else c_tex,
			"open": o_tex if o_tex != null else (m_tex if m_tex != null else c_tex),
			"blink": b_tex if b_tex != null else c_tex
		}
	var pset: Dictionary = _portrait_sets[base_name]
	_tex_closed = pset["closed"]
	_tex_mid = pset["mid"]
	_tex_open = pset["open"]
	_tex_blink = pset["blink"]
	if is_instance_valid(_portrait_rect) and _tex_closed != null:
		_portrait_rect.texture = _tex_closed


func _load_portraits() -> void:
	if mission_id == "mission_02a" or mission_id == "mission_02b":
		_tex_closed = _load_texture_variant("starfall_briefing_duo")
		_tex_mid = _tex_closed
		_tex_open = _tex_closed
		_tex_blink = _tex_closed
		if is_instance_valid(_portrait_rect) and _tex_closed != null:
			_portrait_rect.texture = _tex_closed
	else:
		_set_active_portrait_set("admiral_vance")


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
	b.add_theme_stylebox_override("normal", _make_style(Color(0.055, 0.095, 0.145), accent, 6, 8))
	b.add_theme_stylebox_override("hover", _make_style(Color(0.09, 0.15, 0.22), accent.lightened(0.2), 6, 8))
	b.add_theme_stylebox_override("pressed", _make_style(Color(0.12, 0.20, 0.28), accent, 6, 8))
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
	card.custom_minimum_size = Vector2(980.0, 560.0)
	card.add_theme_stylebox_override("panel", _make_style(COLOR_PANEL, COLOR_EDGE, 10, 16))
	center.add_child(card)

	var root_col: VBoxContainer = VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 12)
	card.add_child(root_col)

	# Header
	var hdr: HBoxContainer = HBoxContainer.new()
	var hdr_left: VBoxContainer = VBoxContainer.new()
	hdr_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_left.add_theme_constant_override("separation", 2)
	var camp_node: Node = get_node_or_null("/root/CampaignState")
	var cmdr = camp_node.get_commander() if (camp_node != null and camp_node.has_method("get_commander")) else null
	var flagship_name: String = "RANS DAUNTLESS" if mission_id == "mission_09" else "RANS WARSPITE"
	var recipient_line: String = (
		"REPUBLIC OF ALCYONE NAVY  ·  EYES-ONLY FOR %s (%s)  ·  %s" % [cmdr.get_short_title(), cmdr.get_style_title(), flagship_name]
		if cmdr != null
		else "REPUBLIC OF ALCYONE NAVY  ·  HOME FLEET COMMAND"
	)
	hdr_left.add_child(_make_label(recipient_line, 11, COLOR_GHOST))
	var briefing_title: String = "MISSION 01: DIPLOMATIC IMMUNITY  —  EYES-ONLY BRIEFING"
	match mission_id:
		"mission_09":
			briefing_title = "MISSION 09: OPERATION PHOENIX  —  EYES-ONLY BRIEFING"
		"mission_08":
			briefing_title = "MISSION 08: THE DEFENSE OF NEW GENEVA  —  EYES-ONLY BRIEFING"
		"mission_07":
			briefing_title = "MISSION 07: BROKEN FORGE  —  EYES-ONLY BRIEFING"
		"mission_06":
			briefing_title = "MISSION 06: TWILIGHT ENVOY  —  EYES-ONLY BRIEFING"
		"mission_05":
			briefing_title = "MISSION 05: SOVEREIGN WITNESS  —  EYES-ONLY BRIEFING"
		"mission_04":
			briefing_title = "MISSION 04: OPERATION LIFELINE  —  EYES-ONLY BRIEFING"
		"mission_03":
			briefing_title = "MISSION 03: OPERATION GLAIVE  —  EYES-ONLY BRIEFING"
		"mission_02a":
			briefing_title = "MISSION 02A: OPERATION STARFALL  —  EYES-ONLY BRIEFING"
		"mission_02b":
			briefing_title = "MISSION 02B: GHOST TRAIL  —  EYES-ONLY BRIEFING"
	hdr_left.add_child(_make_label(briefing_title, 18, COLOR_TEXT))
	hdr.add_child(hdr_left)

	var class_badge: PanelContainer = PanelContainer.new()
	class_badge.add_theme_stylebox_override("panel", _make_style(Color(0.22, 0.04, 0.04, 0.9), COLOR_ALERT, 5, 8))
	class_badge.add_child(_make_label("CLEARANCE: STARLIGHT-OMEGA", 10, COLOR_ALERT))
	hdr.add_child(class_badge)
	root_col.add_child(hdr)

	root_col.add_child(HSeparator.new())

	# Split body: Left Video Monitor (60%) + Right Scannable Tactical Card (40%)
	var body: HBoxContainer = HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_col.add_child(body)

	# --- LEFT: VIDEO COMM FEED + SUBTITLES ---
	var left_col: VBoxContainer = VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.45
	left_col.add_theme_constant_override("separation", 8)
	body.add_child(left_col)

	var monitor_frame: PanelContainer = PanelContainer.new()
	monitor_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	monitor_frame.add_theme_stylebox_override("panel", _make_style(Color(0.01, 0.02, 0.035), COLOR_GHOST, 6, 3))
	left_col.add_child(monitor_frame)

	var clip_box: Control = Control.new()
	clip_box.clip_contents = true
	clip_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	monitor_frame.add_child(clip_box)

	_portrait_rect = TextureRect.new()
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait_rect.anchor_left = 0.0
	_portrait_rect.anchor_top = 0.0
	_portrait_rect.anchor_right = 1.0
	_portrait_rect.anchor_bottom = 1.0
	_portrait_rect.offset_left = -12.0
	_portrait_rect.offset_top = -8.0
	_portrait_rect.offset_right = 12.0
	_portrait_rect.offset_bottom = 8.0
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
	_video_player.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_video_player.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_video_player.finished.connect(_on_video_finished)
	video_aspect.add_child(_video_player)

	_feed_overlay = SubspaceFeedOverlay.new()
	if mission_id == "mission_02a" or mission_id == "mission_02b":
		_feed_overlay.speaker_line_1 = "ADM. A. VANCE & CMDR. C. THORNE (RNI)"
		_feed_overlay.speaker_line_2 = "HOME FLEET COMMAND & NAVAL INTELLIGENCE"
	_feed_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_box.add_child(_feed_overlay)

	var sub_panel: PanelContainer = PanelContainer.new()
	sub_panel.custom_minimum_size.y = 66.0
	sub_panel.add_theme_stylebox_override("panel", _make_style(Color(0.02, 0.036, 0.058), COLOR_EDGE, 6, 10))
	left_col.add_child(sub_panel)
	_subtitle_label = _make_label("", 12, COLOR_TEXT, true)
	sub_panel.add_child(_subtitle_label)

	# --- RIGHT: SCANNABLE TACTICAL DOSSIER ---
	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 1.0
	right_panel.add_theme_stylebox_override("panel", _make_style(Color(0.03, 0.052, 0.082), COLOR_EDGE, 6, 12))
	body.add_child(right_panel)

	var rcol: VBoxContainer = VBoxContainer.new()
	rcol.add_theme_constant_override("separation", 10)
	right_panel.add_child(rcol)

	if mission_id == "mission_09":
		rcol.add_child(_make_label("TACTICAL SUMMARY  ·  CINDER SYSTEM — OPERATION PHOENIX (4.6 LM)", 11, COLOR_GHOST))
		rcol.add_child(_make_label("TF 14.2 (RANS DAUNTLESS + MIRAGE EW)  +  TF 16.1 (CENTURION)  +  TF 16.2 (BULWARK)", 10, COLOR_MUTED))
		rcol.add_child(_make_label("• Alcyone has declared war on Vaelor and mobilized its War Economy. Three task forces converge on Cinder from West, North, and South.", 11, COLOR_TEXT, true))
		rcol.add_child(_make_label("• WEST (PLAYER): Command Fast Intervention Group TF 14.2 aboard RANS Dauntless (BC-22) with Glaives + Project Mirage EW penetration-aid decoys.", 11, COLOR_FRIENDLY, true))
		rcol.add_child(_make_label("• PHASE 1: Silence Ashfall's Orbital Defense Station (ODP Caldera Watch) so Maj. Gen. Elena Morales's Marines can breach and secure the drop corridor.", 11, COLOR_GOLD, true))
		rcol.add_child(_make_label("• PHASE 2 & 3: Intercept unexpected Vaelor counterattacks and protect both Marine Landing Ship Carriers (Centurion & Bulwark) until the orbital drop onto Ashfall succeeds!", 11, COLOR_ALERT, true))
	elif mission_id == "mission_08":
		rcol.add_child(_make_label("TACTICAL SUMMARY  ·  NEW GENEVA VERIDIAN HYPER-BOUNDARY (10.1 LM)", 11, COLOR_GHOST))
		rcol.add_child(_make_label("TF 14.2 (WARSPITE — GLAIVE 10.2 LM)  +  TF 14.4 (SOVEREIGN — STARLANCE 7.5 LM)", 10, COLOR_MUTED))
		rcol.add_child(_make_label("• Alcyone Intelligence intercepted Vaelor's plan to seize New Geneva and starve the Republic into a truce while cementing Veridian and Cinder.", 11, COLOR_TEXT, true))
		rcol.add_child(_make_label("• Relief units now cover Vespera. Coordinate BOTH TF 14.2 and sister TF 14.4 (RANS Sovereign) along the Veridian boundary.", 11, COLOR_FRIENDLY, true))
		rcol.add_child(_make_label("• JOINT COMMAND: Press F2 (or click Sovereign / Flag Comms) to plot TF 14.4 waypoints, set directives (HOLD / INTERCEPT / PINCER / SUPPORT), or fire Joint ToT Barrages.", 11, COLOR_GOLD, true))
		rcol.add_child(_make_label("• CRITICAL: TF 14.4 carries Starlances (7.5 lm) only after Vespera's loss. Stop every Vaelor Dominion LHA before it reaches New Geneva II!", 11, COLOR_ALERT, true))
	elif mission_id == "mission_07":
		rcol.add_child(_make_label("TACTICAL SUMMARY  ·  VESPERA SYSTEM (9.2 LM INDUSTRIAL BASTION)", 11, COLOR_GHOST))
		rcol.add_child(_make_label("TASK FORCE 14.2 (WARSPITE, VALIANT, SPITFIRE, GALLANT, HALCYON — GLAIVE)", 10, COLOR_MUTED))
		rcol.add_child(_make_label("• With Veridian and Cinder occupied and the USF deadlocked, Vespera's orbital factories are Alcyone's lifeline.", 11, COLOR_TEXT, true))
		rcol.add_child(_make_label("• Patrol the Barrow's Drift jump gate on Vespera's SE 9.2 lm hyper-limit to guard against strikes from Cinder.", 11, COLOR_FRIENDLY, true))
		rcol.add_child(_make_label("• WARNING: Watch long-range passive sensors—ballistic cold-coast raiders can slip past the jump gates dark.", 11, COLOR_ALERT, true))
		rcol.add_child(_make_label("• OBJECTIVE: Drive any Vaelor intruders out of Vespera and inflict maximum losses before they escape to hyper.", 11, COLOR_GOLD, true))
	elif mission_id == "mission_06":
		rcol.add_child(_make_label("TACTICAL SUMMARY  ·  CINDER SYSTEM (4.6 LM RED-DWARF CORRIDOR)", 11, COLOR_GHOST))
		rcol.add_child(_make_label("TASK FORCE 14.2 (WARSPITE, SPITFIRE, GALLANT — GLAIVE) + RANS MERCURY", 10, COLOR_MUTED))
		rcol.add_child(_make_label("• Peace talks with Vaelor drag on while the Brotherhood of Ashfall pushes Cinder toward the Hegemony.", 11, COLOR_TEXT, true))
		rcol.add_child(_make_label("• Escort unarmed diplomatic picket RANS Mercury into Cinder I (Ashfall) orbit to meet Governor Tarek Solis.", 11, COLOR_FRIENDLY, true))
		rcol.add_child(_make_label("• Expect dark-running Brotherhood Ash-Wasp LAC swarms (10 LACs across 3 waves) inside Cinder's tight 4.6 lm hyper-limit.", 11, COLOR_ALERT, true))
		rcol.add_child(_make_label("• MANDATORY TARGET: Neutralize the Brotherhood LAC Tender BNS Furnace Queen (board with Marines for Decisive Victory).", 11, COLOR_GOLD, true))
	elif mission_id == "mission_05":
		rcol.add_child(_make_label("TACTICAL SUMMARY  ·  NEW GENEVA POLICING PATROL (CALEDON → VERIDIAN)", 11, COLOR_GHOST))
		rcol.add_child(_make_label("USFN DELEGATION (ARBITER, VALOUR, HERALD) + TASK FORCE 14.2", 10, COLOR_MUTED))
		rcol.add_child(_make_label("• USFN refuses Republic escort; stay ready to surge in when anonymous raiders strike.", 11, COLOR_TEXT, true))
		rcol.add_child(_make_label("• Intercept the pursuit wing and ensure VIP picket USFN Herald reaches the hyper-limit.", 11, COLOR_FRIENDLY, true))
		rcol.add_child(_make_label("• Bonus: Board a surrendered raider with Marines for hard proof of Vaelor's false flag.", 11, COLOR_GOLD, true))
	elif mission_id == "mission_04":
		rcol.add_child(_make_label("TACTICAL SUMMARY  ·  NEW GENEVA CORRIDOR (CALEDON → VESPERA GATE)", 11, COLOR_GHOST))
		rcol.add_child(_make_label("GLAIVE-EQUIPPED TASK FORCE 14.2 + 6 TALOS FREIGHTERS", 10, COLOR_MUTED))
		rcol.add_child(_make_label("• Escort 6 slow Caledon electronics freighters from Caledon Gate to Vespera Gate.", 11, COLOR_TEXT, true))
		rcol.add_child(_make_label("• Expect hidden VHN Scythe-armed Battlecruisers (4 BC + 4 DD) along the flanks.", 11, COLOR_ALERT, true))
		rcol.add_child(_make_label("• Victory: 3+ freighters extracted (5–6 Decisive). 1–2 Partial. 0 Defeat.", 11, COLOR_FRIENDLY, true))
	elif mission_id == "mission_03":
		rcol.add_child(_make_label("TACTICAL SUMMARY  ·  VERIDIAN SYSTEM (NEW GENEVA GATE)", 11, COLOR_GHOST))

		rcol.add_child(_make_label("COMBINED GLAIVE TASK FORCE (VESPERA RENDEZVOUS)", 10, COLOR_MUTED))
		rcol.add_child(_make_label(
			"• RANS Warspite (CL-14) & RANS Valiant (BC-18)\n• RANS Spitfire (DD-42), Gallant (DD-47), Defiant (DD-51), Halcyon (DD-54)\n• All hulls outfitted with Prototype RANS-M3 Glaive (2-Stage, 10.2 lm)",
			11,
			COLOR_TEXT,
			true
		))

		rcol.add_child(HSeparator.new())
		rcol.add_child(_make_label("STRATEGIC CONTEXT  (POST-VERIDIAN)", 10, COLOR_ALERT))
		rcol.add_child(_make_label(
			"Veridian abandoned; USF intervention stalled by Vaelor disinformation. Hegemony is fortifying the New Geneva jump gate under guard by a task force of unknown size.",
			11,
			COLOR_GOLD,
			true
		))

		rcol.add_child(HSeparator.new())
		rcol.add_child(_make_label("PRIMARY OBJECTIVE", 10, COLOR_MUTED))
		rcol.add_child(_make_label(
			"Infiltrate via hyperspace, destroy the Gate Bastion orbital construction, inflict maximum losses on the guarding task force, and HYPER OUT before the Veridian main fleet intercepts you.",
			11,
			COLOR_FRIENDLY,
			true
		))

		rcol.add_child(HSeparator.new())
		rcol.add_child(_make_label("STANDING ORDERS", 10, COLOR_MUTED))
		rcol.add_child(_make_label(
			"• Exploit Glaive 10.2 lm standoff advantage vs Vaelor Scythes (9.4 lm)\n• Destroy Gate Bastion Construction (ODP-NG)\n• Plot HYPER OUT in Astrogator before Veridian main fleet arrives (T+25:00)",
			11,
			COLOR_MUTED,
			true
		))
	elif mission_id == "mission_02a":
		rcol.add_child(_make_label("TACTICAL SUMMARY  ·  TARSIS REACH", 11, COLOR_GHOST))

		rcol.add_child(_make_label("TASK GROUP 14.2  (REINFORCED)", 10, COLOR_MUTED))
		rcol.add_child(_make_label(
			"• RANS Warspite (CL-14) — Flagship + Pod Rack\n• RANS Spitfire (DD-42) & Gallant (DD-47)\n• RANS Spectre (FF-19) — Scout / 3× Ghost Decoys",
			11,
			COLOR_TEXT,
			true
		))

		rcol.add_child(HSeparator.new())
		rcol.add_child(_make_label("TARGET INTELLIGENCE  (RNI)", 10, COLOR_ALERT))
		rcol.add_child(_make_label(
			"Depot 09 (Anvil Station) — Unshielded Vaelor raider drydock above Tarsis IV; VHN Hammerfall docked with cold reactors.",
			11,
			COLOR_GOLD,
			true
		))

		rcol.add_child(HSeparator.new())
		rcol.add_child(_make_label("PRIMARY OBJECTIVE", 10, COLOR_MUTED))
		rcol.add_child(_make_label(
			"Destroy Anvil Station and extract via HYPER OUT with RANS Warspite intact.",
			11,
			COLOR_FRIENDLY,
			true
		))

		rcol.add_child(HSeparator.new())
		rcol.add_child(_make_label("STANDING ORDERS", 10, COLOR_MUTED))
		rcol.add_child(_make_label(
			"• Approach on PASSIVE EMCON; deploy Spectre's Ghost Decoy in EW to spoof VHN pickets\n• Strike Anvil inside 7.0 lm before Hammerfall spools up (06:00)\n• Extract before Relief Squadron arrives (20:00)",
			11,
			COLOR_MUTED,
			true
		))
	elif mission_id == "mission_02b":
		rcol.add_child(_make_label("TACTICAL SUMMARY  ·  NEW GENEVA", 11, COLOR_GHOST))

		rcol.add_child(_make_label("TASK GROUP 14.2", 10, COLOR_MUTED))
		rcol.add_child(_make_label(
			"• RANS Warspite (CL-14) — Flagship\n• RANS Spitfire (DD-42) & Gallant (DD-47)\n• RANS Spectre (FF-19) — Transponder Scanners",
			11,
			COLOR_TEXT,
			true
		))

		rcol.add_child(HSeparator.new())
		rcol.add_child(_make_label("RULES OF ENGAGEMENT  (STRICT)", 10, COLOR_ALERT))
		rcol.add_child(_make_label(
			"3 merchant convoys crowd the lane (including neutral Kagura KSDF Escort Corvette KCV-07). Do NOT fire on unverified hulls!",
			11,
			COLOR_GOLD,
			true
		))

		rcol.add_child(HSeparator.new())
		rcol.add_child(_make_label("PRIMARY OBJECTIVE", 10, COLOR_MUTED))
		rcol.add_child(_make_label(
			"Scan convoys in EW (<=5.5 lm), unmask the disguised Vaelor Q-Ship, cripple its drives (<=45% hull), and board with RANS Talon-1 before Oakhaven escape.",
			11,
			COLOR_FRIENDLY,
			true
		))

		rcol.add_child(HSeparator.new())
		rcol.add_child(_make_label("STANDING ORDERS", 10, COLOR_MUTED))
		rcol.add_child(_make_label(
			"• Interrogate transponders in EW Station\n• Brace for Vaelor ambush from Hades-2 moon shadow\n• Board the crippled Q-Ship via FLAG COMMS",
			11,
			COLOR_MUTED,
			true
		))
	else:
		rcol.add_child(_make_label("TACTICAL SUMMARY  ·  CALEDON SYSTEM", 11, COLOR_GHOST))

		rcol.add_child(_make_label("TASK GROUP 14.2", 10, COLOR_MUTED))
		rcol.add_child(_make_label(
			"• RANS Warspite (CL-14) — Flagship\n• RANS Spitfire (DD-42) — Counter-Missile & PD\n• RANS Gallant (DD-47) — Strike & Screen",
			11,
			COLOR_TEXT,
			true
		))

		rcol.add_child(HSeparator.new())
		rcol.add_child(_make_label("CLASSIFIED CARGO  (EYES ONLY)", 10, COLOR_ALERT))
		rcol.add_child(_make_label(
			"Special Envoy Elena Rostova\nCovert Mutual Defense & Sensor-Sharing Accord with the Caledon Parliament.",
			11,
			COLOR_GOLD,
			true
		))

		rcol.add_child(HSeparator.new())
		rcol.add_child(_make_label("PRIMARY OBJECTIVE", 10, COLOR_MUTED))
		rcol.add_child(_make_label(
			"Escort Warspite safely into Caledon Prime parking orbit (11.1 lm). Expect unflagged Vaelor interference.",
			11,
			COLOR_FRIENDLY,
			true
		))

		rcol.add_child(HSeparator.new())
		rcol.add_child(_make_label("STANDING ORDERS", 10, COLOR_MUTED))
		rcol.add_child(_make_label(
			"• Maintain passive watch until threatened\n• Present sidewalls & deploy escorts if fired upon\n• Unmask hostile raiders if an opportunity arises",
			11,
			COLOR_MUTED,
			true
		))

	# Footer
	var frow: HBoxContainer = HBoxContainer.new()
	frow.add_theme_constant_override("separation", 10)
	root_col.add_child(frow)

	_status_label = _make_label("DECRYPTING...", 11, COLOR_GHOST)
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frow.add_child(_status_label)

	_replay_button = _make_button("REPLAY COMM", COLOR_GHOST)
	_replay_button.custom_minimum_size = Vector2(130.0, 38.0)
	_replay_button.pressed.connect(func() -> void: start_briefing(_muted))
	frow.add_child(_replay_button)

	_begin_button = _make_button("ASSUME COMMAND", COLOR_FRIENDLY)
	_begin_button.custom_minimum_size = Vector2(185.0, 38.0)
	_begin_button.pressed.connect(
		func() -> void:
			stop_briefing()
			command_assumed.emit()
	)
	frow.add_child(_begin_button)
