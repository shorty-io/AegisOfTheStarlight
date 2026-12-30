extends Control

# Post-Mission 06 Story Event: "The Coup of Ashfall" (Cinder System)
# Triggered automatically upon completing Mission 06 (Twilight Envoy) and replayable from the Sector Map.
# Combines an animated Cinder System Tactical Holotank (M1V red dwarf, razor-thin 4.6 lm hyper-limit),
# a 3D Optical Recon Feed (SubViewport) with tidally locked Ashfall, hijacked ODP Ashfall-1, loyalist
# Cinder Defense Flotilla + Ash-Wasp LACs, Vaelor Hegemony capital invasion, articulated PDS battles,
# and Dominion LHA occupation landers, synced to 14 voiced radio transmissions and 3 subspace video broadcasts.

signal event_finished

const ShipMeshBuilder = preload("res://scripts/ship_mesh_builder.gd")
const BridgeAudioScript = preload("res://scripts/bridge_audio.gd")

const COLOR_BG: Color = Color(0.020, 0.014, 0.022, 1.0)
const COLOR_PANEL: Color = Color(0.042, 0.028, 0.038, 0.96)
const COLOR_EDGE: Color = Color(0.46, 0.22, 0.20, 0.90)
const COLOR_TEXT: Color = Color(0.94, 0.92, 0.90)
const COLOR_MUTED: Color = Color(0.68, 0.58, 0.56)
const COLOR_RANS: Color = Color(0.28, 0.86, 1.0)
const COLOR_VHN: Color = Color(0.98, 0.28, 0.26)
const COLOR_TDF: Color = Color(0.95, 0.78, 0.34)
const COLOR_BROTHERHOOD: Color = Color(1.0, 0.44, 0.18)
const COLOR_CSDF: Color = Color(0.46, 0.88, 0.66)
const COLOR_AMBER: Color = Color(1.0, 0.74, 0.28)

const CINDER_SKY_SHADER: String = """
shader_type sky;
uniform vec3 sun_dir = vec3(0.62, 0.26, 0.74);
float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.11, 0.23, 0.37));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash3(i), hash3(i + vec3(1,0,0)), f.x), mix(hash3(i + vec3(0,1,0)), hash3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0,0,1)), hash3(i + vec3(1,0,1)), f.x), mix(hash3(i + vec3(0,1,1)), hash3(i + vec3(1,1,1)), f.x), f.y),
		f.z
	);
}
void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 s = normalize(sun_dir);
	vec3 col = vec3(0.012, 0.006, 0.010);
	float band = exp(-abs(d.y * 0.78 + d.z * 0.52) * 3.6);
	float neb = noise3(d * 3.4 + vec3(1.6, -0.4, 2.1));
	col += vec3(0.16, 0.04, 0.03) * band * (0.45 + 0.85 * neb);
	col += vec3(0.08, 0.02, 0.06) * band * smoothstep(0.52, 0.86, noise3(d * 5.2 - vec3(1.7)));
	vec3 cell = floor(d * 245.0);
	float seed = hash3(cell);
	if (seed > 0.9962) {
		float b = (seed - 0.9962) / 0.0038;
		col += vec3(1.0, 0.86, 0.76) * (0.4 + 0.95 * b);
	}
	float sd = max(0.0, dot(d, s));
	col += vec3(1.0, 0.42, 0.22) * pow(sd, 650.0) * 4.2 + vec3(0.95, 0.28, 0.14) * pow(sd, 26.0) * 0.65;
	COLOR = col;
}
"""

const ASHFALL_PLANET_SHADER: String = """
shader_type spatial;
render_mode cull_back;
uniform vec3 sun_dir = vec3(0.62, 0.26, 0.74);
float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.11, 0.23, 0.37));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash3(i), hash3(i + vec3(1,0,0)), f.x), mix(hash3(i + vec3(0,1,0)), hash3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0,0,1)), hash3(i + vec3(1,0,1)), f.x), mix(hash3(i + vec3(0,1,1)), hash3(i + vec3(1,1,1)), f.x), f.y),
		f.z
	);
}
float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise3(p);
		p = p * 2.06 + vec3(2.9, 1.7, 4.3);
		a *= 0.5;
	}
	return v;
}
varying vec3 obj_n;
void vertex() {
	obj_n = normalize(NORMAL);
}
void fragment() {
	vec3 n = normalize(obj_n);
	vec3 s = normalize(sun_dir);
	float day_amt = dot(n, s);
	float rocky = fbm(n * 4.4 + vec3(0.8, -0.6, 1.9));
	float dust = smoothstep(0.56, 0.80, fbm(n * 5.8 + vec3(TIME * 0.01, 0.0, -TIME * 0.006)));

	// Tidally locked zones: scorching basalt day-side, twilight mining belt, frozen obsidian night-side
	vec3 day_crust = mix(vec3(0.30, 0.14, 0.10), vec3(0.52, 0.24, 0.14), rocky);
	vec3 twilight_rock = mix(vec3(0.18, 0.15, 0.16), vec3(0.34, 0.26, 0.22), rocky);
	vec3 night_ice = mix(vec3(0.05, 0.07, 0.11), vec3(0.12, 0.15, 0.20), rocky);

	vec3 surf = mix(night_ice, twilight_rock, smoothstep(-0.25, 0.12, day_amt));
	surf = mix(surf, day_crust, smoothstep(0.16, 0.55, day_amt));
	surf = mix(surf, vec3(0.68, 0.42, 0.30), dust * 0.38);

	// Magma fissures on sun-baked day-side
	float lava_crack = smoothstep(0.66, 0.78, fbm(n * 11.0)) * smoothstep(0.28, 0.72, day_amt);
	// Glowing Caldera City & mining belt lights along the twilight terminator
	float term_band = exp(-pow((day_amt - 0.04) * 5.2, 2.0));
	float city_dots = smoothstep(0.72, 0.86, noise3(n * 28.0)) * term_band;

	float ndl = max(0.0, dot(normalize(NORMAL), normalize((VIEW_MATRIX * vec4(sun_dir, 0.0)).xyz)));
	float fres = pow(1.0 - max(0.0, dot(normalize(NORMAL), VIEW)), 3.0);
	ALBEDO = surf;
	ROUGHNESS = 0.78;
	EMISSION = vec3(1.0, 0.34, 0.08) * lava_crack * 1.45
		+ vec3(1.0, 0.76, 0.34) * city_dots * 1.35
		+ vec3(0.95, 0.32, 0.16) * fres * (0.28 + 0.72 * ndl) * 1.25;
}
"""

const FIREBALL_SHADER: String = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;
uniform vec4 core_color : source_color = vec4(1.0, 0.96, 0.82, 1.0);
uniform vec4 mid_color : source_color = vec4(1.0, 0.42, 0.10, 1.0);
uniform vec4 edge_color : source_color = vec4(0.30, 0.06, 0.03, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float seed_offset = 0.0;
varying vec3 local_pos;
float turb(vec3 p) {
	float n = 0.0;
	n += sin(p.x * 3.1 + seed_offset) * cos(p.y * 2.9 - seed_offset) * sin(p.z * 3.3 + progress * 4.0);
	n += 0.5 * sin(p.x * 6.7 - p.z * 5.9 + progress * 7.0) * cos(p.y * 6.3 + seed_offset);
	n += 0.25 * cos(p.x * 13.1 + p.y * 11.7 - p.z * 12.3);
	return n * 0.5 + 0.5;
}
void vertex() {
	local_pos = VERTEX;
	float t = turb(VERTEX * 1.45 + vec3(progress * 1.2));
	VERTEX += NORMAL * (t - 0.35) * (0.35 + progress * 0.65);
}
void fragment() {
	float n = turb(local_pos * 2.1 + vec3(progress * 1.8));
	float fresnel = pow(abs(dot(NORMAL, VIEW)), 0.75);
	float heat = clamp((1.0 - progress * 0.92) * (0.45 + 0.85 * n) * (0.55 + 0.65 * fresnel), 0.0, 1.0);
	vec3 col = mix(edge_color.rgb, mid_color.rgb, smoothstep(0.18, 0.58, heat));
	col = mix(col, core_color.rgb, smoothstep(0.58, 0.92, heat));
	float dissolve = smoothstep(progress * 0.95, progress * 0.95 + 0.32, n * 0.85 + fresnel * 0.35);
	float alpha = clamp(dissolve * (1.0 - smoothstep(0.68, 1.0, progress)) * (0.4 + 0.6 * fresnel), 0.0, 1.0);
	ALBEDO = col * (1.6 + (1.0 - progress) * 3.2);
	ALPHA = alpha;
}
"""

const SHOCKWAVE_SHADER: String = """
shader_type spatial;
render_mode blend_add, depth_draw_opaque, cull_disabled, unshaded;
uniform vec4 ring_color : source_color = vec4(1.0, 0.62, 0.28, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	float fade = pow(clamp(1.0 - progress, 0.0, 1.0), 1.5);
	float fresnel = 0.45 + 0.55 * (1.0 - abs(dot(NORMAL, VIEW)));
	ALBEDO = ring_color.rgb * (3.0 * fade);
	ALPHA = clamp(fade * fresnel * 0.95, 0.0, 1.0);
}
"""

# 14 synchronized narrative beats matching assets/audio/voices/cinder_01..14.mp3
# Includes 3 full-motion subspace video broadcasts (Governor Solis, High Admiral Kaelen, Director Voss).
const STORY_BEATS: Array[Dictionary] = [
	{
		"voice_id": "cinder_01",
		"act": 1,
		"act_title": "ACT I — THE COUP IN CALDERA CITY",
		"cam_stage": "ASHFALL_COUP",
		"cam_label": "OPTICAL DRONE 01 // CINDER I (ASHFALL) & ORBITAL DEFENSE RING",
		"speaker": "ASHFALL ORBITAL CONTROL",
		"faction": "TDF",
		"text": "Cinder Control to Orbital Defense Ring. Forty-eight hours since the Alcyone Mutual Defense Accord was signed—wait! Unscheduled gunships over Caldera City! Brotherhood of Ashfall militants are storming the Government Complex!",
		"fallback_dur": 12.6,
		"post_hold": 1.1,
		"sfx": "klaxon"
	},
	{
		"voice_id": "cinder_02",
		"act": 1,
		"act_title": "ACT I — ORBITAL DEFENSES SEIZED",
		"cam_stage": "ASHFALL_COUP",
		"cam_label": "OPTICAL DRONE 03 // ODP ASHFALL-1 HIJACKED BY EXTREMISTS",
		"speaker": "ODP ASHFALL-ONE [COMPROMISED]",
		"faction": "BROTHERHOOD",
		"text": "This is Orbital Platform Ashfall-One. The corrupt Solis regime has sold Cinder to foreign warmongers. We have seized the capital and primary orbital defense batteries. Loyalist units, stand down or be fired upon!",
		"fallback_dur": 19.6,
		"post_hold": 1.3,
		"sfx": "battle_stations"
	},
	{
		"voice_id": "cinder_03",
		"act": 2,
		"act_title": "ACT II — LOYALIST COUNTER-MOBILIZATION",
		"cam_stage": "LOYALIST_RALLY",
		"cam_label": "OPTICAL DRONE 05 // CINDER DEFENSE FLOTILLA RALLYING ON ASHFALL-2",
		"speaker": "CINDER DEFENSE FLOTILLA (CDF-01)",
		"faction": "TDF",
		"text": "All loyalist squadrons, hold formation on Ashfall-Two! Brotherhood insurgents have locked down the capital, but the loyalist army is mobilizing across the twilight belt to retake Caldera City!",
		"fallback_dur": 11.1,
		"post_hold": 1.0,
		"sfx": "comms"
	},
	{
		"voice_id": "cinder_04",
		"act": 2,
		"act_title": "ACT II — EMERGENCY BROADCAST FROM ASHFALL",
		"cam_stage": "LOYALIST_RALLY",
		"cam_label": "EMERGENCY VIDEO FEED // DEPUTY GOVERNOR NADIA SERIS (ASHFALL GOVERNMENT)",
		"video_path": "res://assets/video/cinder_loyalist_mayday.ogv",
		"speaker": "DEPUTY GOVERNOR NADIA SERIS (ASHFALL GOVERNMENT)",
		"faction": "TDF",
		"text": "Citizens of Cinder, and our allies in Alcyone! Right-wing extremists have launched an armed coup against your lawful government. Our loyalist forces are already rallying to crush these usurpers—hold the line and do not yield!",
		"fallback_dur": 14.9,
		"post_hold": 1.2,
		"sfx": "comms"
	},
	{
		"voice_id": "cinder_05",
		"act": 3,
		"act_title": "ACT III — HEGEMONY FLEET TRANSLATION",
		"cam_stage": "HEGEMONY_ARRIVAL",
		"cam_label": "OPTICAL RECON 02 // MASSIVE VHN HYPER-SPIKE ON 4.6 LM HYPER-LIMIT",
		"speaker": "CDF SENSORS (ASHFALL-TWO)",
		"faction": "TDF",
		"text": "Emergency! Massive gravitic shear on the Tarsis Reach vector—right on Cinder's four-point-six light-minute hyper-limit! Multiple Vaelor Hegemony capital signatures translating straight into missile range!",
		"fallback_dur": 11.9,
		"post_hold": 1.6,
		"sfx": "klaxon"
	},
	{
		"voice_id": "cinder_06",
		"act": 3,
		"act_title": "ACT III — COORDINATED INVASION FORCE",
		"cam_stage": "HEGEMONY_ARRIVAL",
		"cam_label": "OPTICAL RECON 04 // VHN CAPITAL FLEET & DOMINION ASSAULT CARRIERS",
		"speaker": "CINDER DEFENSE FLOTILLA (CDF-01)",
		"faction": "TDF",
		"text": "Confirming two Hegemony battleships, three battlecruisers, four cruisers, ten destroyers—and four Dominion assault carriers! They timed this with the coup! Every loyalist corvette and LAC flight, intercept vector now!",
		"fallback_dur": 14.9,
		"post_hold": 1.5,
		"sfx": "battle_stations"
	},
	{
		"voice_id": "cinder_07",
		"act": 4,
		"act_title": "ACT IV — DESTRUCTION OF THE CINDER NAVY",
		"cam_stage": "CINDER_NAVY_FALL",
		"cam_label": "CLOSE ZOOM // CINDER DEFENSE FLOTILLA OVERWHELMED BY VHN SALVOS",
		"speaker": "CDF CORVETTE 'IRONEMBER'",
		"faction": "TDF",
		"text": "Vampires inbound from the Hegemony fleet—and hijacked Ashfall-One is firing into our backs! Our point defense is overwhelmed! We're outgunned ten to one!",
		"fallback_dur": 9.2,
		"post_hold": 2.8,
		"sfx": "impact"
	},
	{
		"voice_id": "cinder_08",
		"act": 4,
		"act_title": "ACT IV — COURIER BREAKOUT & ALLIANCE CALL",
		"cam_stage": "CINDER_NAVY_FALL",
		"cam_label": "CLOSE ZOOM // ASHFALL-2 SILENCED — COURIER SWIFT-FOUR BREAKING ORBIT",
		"speaker": "CINDER DEFENSE FLOTILLA (CDF-01)",
		"faction": "TDF",
		"text": "Half the flotilla is gone and Ashfall-Two just went dark! Courier picket Swift-Four, break orbit at maximum burn for New Geneva! Invoke the Alcyone Mutual Defense Clause—tell them Cinder is under Hegemony invasion!",
		"fallback_dur": 19.1,
		"post_hold": 2.4,
		"sfx": "impact"
	},
	{
		"voice_id": "cinder_09",
		"act": 4,
		"act_title": "ACT IV — SWIFT-FOUR ESCAPES TO HYPER",
		"cam_stage": "CINDER_NAVY_FALL",
		"cam_label": "OPTICAL DRONE 07 // CDF COURIER SWIFT-FOUR CLEARING HYPER-LIMIT",
		"speaker": "CDF COURIER 'SWIFT-FOUR'",
		"faction": "TDF",
		"text": "Copy, Flotilla Command! Clearing the hyper-limit under heavy jamming—full tactical log encrypted. Alcyone and Caledon will hear this!",
		"fallback_dur": 8.6,
		"post_hold": 1.6,
		"sfx": "comms"
	},
	{
		"voice_id": "cinder_10",
		"act": 5,
		"act_title": "ACT V — THE 'LIBERATION' PRETEXT",
		"cam_stage": "OCCUPATION_ORBIT",
		"cam_label": "INTERCEPTED VIDEO // HIGH ADMIRAL VIKTOR KAELEN (VHN 1ST FLEET)",
		"video_path": "res://assets/video/cinder_kaelen_liberation.ogv",
		"speaker": "HIGH ADMIRAL VIKTOR KAELEN (VHN 1ST FLEET)",
		"faction": "VHN",
		"text": "People of Cinder. The Vaelor Hegemony enters your system at the urgent invitation of Cinder's patriotic authorities, to liberate your population from an illegitimate government and restore order. Resistance is futile.",
		"fallback_dur": 17.8,
		"post_hold": 1.4,
		"sfx": "comms"
	},
	{
		"voice_id": "cinder_11",
		"act": 5,
		"act_title": "ACT V — PUPPET REGIME INSTALLED",
		"cam_stage": "OCCUPATION_ORBIT",
		"cam_label": "INTERCEPTED VIDEO // DIRECTOR GARRICK VOSS (CINDER NATIONAL DIRECTORATE)",
		"video_path": "res://assets/video/cinder_puppet_regime.ogv",
		"speaker": "DIRECTOR GARRICK VOSS (CINDER DIRECTORATE)",
		"faction": "BROTHERHOOD",
		"text": "The treasonous Solis administration is dissolved! By authority of the Cinder National Directorate, the Alcyone accord is null and void. We welcome the Vaelor Hegemony Navy as guardians of Ashfall's sovereignty.",
		"fallback_dur": 17.9,
		"post_hold": 1.4,
		"sfx": "comms"
	},
	{
		"voice_id": "cinder_12",
		"act": 5,
		"act_title": "ACT V — HEGEMONY NAVAL OCCUPATION",
		"cam_stage": "OCCUPATION_ORBIT",
		"cam_label": "ORBITAL CAM // VHN DOMINION LHAs LANDING OCCUPATION GARRISONS ON ASHFALL",
		"speaker": "CMDR. CLARA THORNE (RNI ANALYSIS)",
		"faction": "RANS",
		"text": "RNI confirms Dominion assault carriers are landing Hegemony occupation garrisons across Ashfall's capital and orbital defenses. Vaelor's puppet regime now controls Cinder—and its rare-earth superconductor mines.",
		"fallback_dur": 14.3,
		"post_hold": 3.0,
		"sfx": "comms"
	},
	{
		"voice_id": "cinder_13",
		"act": 6,
		"act_title": "ACT VI — THE ALLIANCE TREATY CRISIS",
		"cam_stage": "STRATEGIC_OUTLOOK",
		"cam_label": "ORBITAL LOCKDOWN // VHN OCCUPATION FLEET OVER CINDER I (ASHFALL)",
		"speaker": "AMBASSADOR DUNCAN HALDANE (CALEDON)",
		"faction": "CSDF",
		"text": "Admiral Vance, the Cinder-Alcyone Defense Accord binds signatories to stand beside any attacked member. With Veridian and Cinder both under Hegemony warships, Caledon and Alcyone are being encircled.",
		"fallback_dur": 14.9,
		"post_hold": 1.4,
		"sfx": "comms"
	},
	{
		"voice_id": "cinder_14",
		"act": 6,
		"act_title": "ACT VI — THE STORM IS HERE",
		"cam_stage": "STRATEGIC_OUTLOOK",
		"cam_label": "RNI STRATEGIC ASSESSMENT // CINDER FALLEN — MUTUAL DEFENSE OBLIGATIONS",
		"speaker": "FLEET ADMIRAL ALISTAIR VANCE (RANS)",
		"faction": "RANS",
		"text": "The Hegemony didn't just steal a system—they engineered a coup to shatter our alliance and bleed our sensor supply chain. Defending our own borders is no longer enough. Prepare the fleet. The storm is here.",
		"fallback_dur": 17.6,
		"post_hold": 3.6,
		"sfx": "comms"
	}
]

var _audio: Node = null
var _voice_player: AudioStreamPlayer = null
var _paused: bool = false
var _speed: float = 1.0
var _muted: bool = false
var _beat_index: int = -1
var _beat_elapsed: float = 0.0
var _beat_voice_done: bool = false
var _beat_post_pause: float = 0.0
var _total_time: float = 0.0
var _finished: bool = false
var _standalone_mode: bool = true

# UI references
var _act_label: Label
var _progress_label: Label
var _pause_btn: Button
var _speed_btn: Button
var _mute_btn: Button
var _continue_btn: Button
var _cam_caption_label: Label
var _video_clip: Control
var _video_aspect: AspectRatioContainer
var _video_player: VideoStreamPlayer
var _active_box: PanelContainer
var _active_speaker_label: Label
var _active_line_label: Label
var _transcript_box: VBoxContainer
var _transcript_scroll: ScrollContainer
var _holotank: CinderHolotankCanvas

# 3D Optical Feed & Dynamic Combat VFX
var _viewport_3d: SubViewport
var _world_3d: Node3D
var _camera_3d: Camera3D
var _stage_root: Node3D
var _fx_container: Node3D
var _current_cam_stage: String = ""
var _stage_time: float = 0.0
var _stage_actors: Dictionary = {}
var _stage_pd_turrets: Array[Node3D] = []
var _stage_sidewalls: Array[MeshInstance3D] = []
var _active_fx: Array[Dictionary] = []
var _pd_burst_timer: float = 0.0
var _explosion_timer: float = 0.0
var _cam_shake: float = 0.0
var _vfx_rng: RandomNumberGenerator = RandomNumberGenerator.new()


# ---------------------------------------------------------------------------
# Cinder System Tactical Holotank Canvas (M1V Red Dwarf, 4.6 lm Hyper-Limit)
# ---------------------------------------------------------------------------
class CinderHolotankCanvas extends Control:
	var beat_index: int = 0
	var beat_elapsed: float = 0.0
	var total_time: float = 0.0
	var act: int = 1

	const POS_STAR: Vector2 = Vector2(0.50, 0.50)
	const POS_ASHFALL: Vector2 = Vector2(0.50, 0.34)
	const POS_ODP1: Vector2 = Vector2(0.60, 0.28)
	const POS_ODP2: Vector2 = Vector2(0.40, 0.28)
	const POS_GATE_GENEVA: Vector2 = Vector2(0.11, 0.62)
	const POS_VEC_TARSIS: Vector2 = Vector2(0.89, 0.34)
	const POS_VEC_DRIFT: Vector2 = Vector2(0.62, 0.89)

	func _process(_delta: float) -> void:
		queue_redraw()

	func _pt(norm: Vector2) -> Vector2:
		var pad: Vector2 = Vector2(36.0, 42.0)
		var usable: Vector2 = Vector2(maxf(120.0, size.x - pad.x * 2.0), maxf(120.0, size.y - pad.y * 2.0))
		return pad + Vector2(norm.x * usable.x, norm.y * usable.y)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.018, 0.012, 0.018, 1.0), true)

		var center: Vector2 = _pt(POS_STAR)
		var rx: float = minf(size.x, size.y) * 0.43

		# Hyper-limit & orbital rings (warm red-dwarf amber/crimson)
		for frac in [0.36, 0.68, 1.0]:
			draw_arc(center, rx * frac, 0.0, TAU, 72, Color(0.54, 0.24, 0.20, 0.24 if frac < 1.0 else 0.55), 1.4)
		draw_line(Vector2(center.x - rx, center.y), Vector2(center.x + rx, center.y), Color(0.42, 0.20, 0.18, 0.16), 1.0)
		draw_line(Vector2(center.x, center.y - rx), Vector2(center.x, center.y + rx), Color(0.42, 0.20, 0.18, 0.16), 1.0)

		var sweep_ang: float = fmod(total_time * 0.58, TAU)
		draw_line(center, center + Vector2(cos(sweep_ang), sin(sweep_ang)) * rx, Color(1.0, 0.46, 0.26, 0.20), 1.6)

		var font: Font = ThemeDB.fallback_font
		draw_string(font, Vector2(18.0, 22.0), "CINDER SYSTEM  ·  HYPER-LIMIT 4.6 LM (M1V RED DWARF)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.56, 0.36, 0.90))
		draw_string(font, Vector2(size.x - 196.0, 22.0), "PLAYBACK T+%02d:%02d" % [int(total_time) / 60, int(total_time) % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.95, 0.78, 0.35, 0.90))

		# Primary Star: Cinder (M1V Red Dwarf)
		draw_circle(center, 22.0, Color(0.95, 0.28, 0.14, 0.22))
		draw_circle(center, 11.0, Color(1.0, 0.44, 0.24, 0.96))
		draw_string(font, center + Vector2(-28.0, 28.0), "CINDER (M1V)", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.58, 0.38, 0.85))

		# Jump Vectors
		var p_geneva: Vector2 = _pt(POS_GATE_GENEVA)
		var p_tarsis: Vector2 = _pt(POS_VEC_TARSIS)
		var p_drift: Vector2 = _pt(POS_VEC_DRIFT)
		_draw_gate(p_geneva, "NEW GENEVA VECTOR", Color(0.32, 0.86, 1.0))
		_draw_gate(p_tarsis, "TARSIS REACH" + (" [VHN BREACH]" if beat_index >= 4 else ""), Color(0.98, 0.30, 0.26) if beat_index >= 4 else Color(0.92, 0.52, 0.36))
		_draw_gate(p_drift, "BARROW'S DRIFT", Color(0.84, 0.70, 0.46))

		# Cinder I (Ashfall)
		var p_ash: Vector2 = _pt(POS_ASHFALL)
		var ash_col: Color = Color(0.98, 0.30, 0.26) if beat_index >= 10 else (Color(1.0, 0.52, 0.20) if beat_index >= 1 else Color(0.95, 0.78, 0.34))
		draw_circle(p_ash, 21.0, Color(ash_col.r * 0.25, ash_col.g * 0.20, ash_col.b * 0.18, 0.9))
		draw_circle(p_ash, 13.0, ash_col)
		draw_arc(p_ash, 24.0, 0.0, TAU, 40, Color(ash_col.r, ash_col.g, ash_col.b, 0.62), 1.5)
		var ash_status: String = "CINDER I (ASHFALL)"
		if beat_index >= 11:
			ash_status += "  [VHN PUPPET REGIME]"
		elif beat_index >= 9:
			ash_status += "  [VHN OCCUPIED]"
		elif beat_index >= 2:
			ash_status += "  [LOYALIST COUNTER-ATTACK]"
		elif beat_index >= 0:
			ash_status += "  [CALDERA CAPITAL COUP!]"
		draw_string(font, p_ash + Vector2(-72.0, -30.0), ash_status, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ash_col)

		# Coup flash ring on Caldera City
		if beat_index <= 3:
			var c_ring: float = 14.0 + fmod(total_time * 18.0, 26.0)
			draw_arc(p_ash, c_ring, 0.0, TAU, 28, Color(1.0, 0.42, 0.18, 0.70), 1.8)

		# Orbital Defense Platforms: ODP Ashfall-1 (seized by Brotherhood on Beat 1) & ODP Ashfall-2 (Loyalist)
		var p_odp1: Vector2 = _pt(POS_ODP1)
		var p_odp2: Vector2 = _pt(POS_ODP2)
		var odp1_col: Color = Color(0.98, 0.30, 0.26) if beat_index >= 9 else (Color(1.0, 0.44, 0.18) if beat_index >= 1 else Color(0.95, 0.78, 0.34))
		var odp1_lbl: String = "ODP ASHFALL-1" + (" [VHN GARRISON]" if beat_index >= 11 else (" [COUP HIJACKED]" if beat_index >= 1 else ""))
		_draw_diamond(p_odp1, 9.5, odp1_col)
		draw_string(font, p_odp1 + Vector2(12.0, -4.0), odp1_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, odp1_col)

		var odp2_dark: bool = beat_index >= 7
		var odp2_col: Color = Color(0.98, 0.30, 0.26) if beat_index >= 11 else (Color(0.55, 0.48, 0.46) if odp2_dark else Color(0.46, 0.92, 0.68))
		var odp2_lbl: String = "ODP ASHFALL-2" + (" [VHN BOARDED]" if beat_index >= 11 else (" [DESTROYED]" if odp2_dark else " [LOYALIST]"))
		_draw_diamond(p_odp2, 9.5, odp2_col)
		draw_string(font, p_odp2 + Vector2(-118.0, -4.0), odp2_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, odp2_col)

		# Cinder Defense Flotilla (CDF) — weak defending Navy
		var cdf_start: Vector2 = p_odp2 + Vector2(-10.0, 26.0)
		var cdf_pos: Vector2 = cdf_start
		if beat_index >= 5 and beat_index <= 8:
			var move_t: float = clampf((float(beat_index - 5) + beat_elapsed * 0.08) / 3.0, 0.0, 1.0)
			cdf_pos = cdf_start.lerp(p_ash + Vector2(74.0, 24.0), move_t)

		if beat_index < 8:
			var cdf_ships: int = 5 if beat_index < 6 else (3 if beat_index == 6 else 1)
			var cdf_oob: String = "2 KCV · 2 DD · 8 LAC" if beat_index < 6 else ("1 KCV · 1 DD · 3 LAC [CRITICAL]" if beat_index == 6 else "SURVIVORS OVERWHELMED")
			_draw_fleet_cluster(cdf_pos, (p_tarsis - cdf_pos).normalized(), Color(0.95, 0.78, 0.34), cdf_ships)
			draw_string(font, cdf_pos + Vector2(-78.0, 24.0), "CINDER NAVY (CDF)  [%s]" % cdf_oob, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.98, 0.84, 0.42))
		elif beat_index == 8:
			var blast_p: float = clampf(1.0 - beat_elapsed * 0.45, 0.0, 1.0)
			if blast_p > 0.0:
				draw_arc(cdf_pos, 12.0 + (1.0 - blast_p) * 28.0, 0.0, TAU, 28, Color(1.0, 0.48, 0.22, blast_p), 2.2)

		# Courier Picket 'Swift-Four' breaking orbit for New Geneva (Beats 7-8)
		if beat_index >= 7 and beat_index <= 9:
			var cour_t: float = clampf((float(beat_index - 7) + clampf(beat_elapsed / 10.0, 0.0, 1.0)) / 2.2, 0.0, 1.0)
			var cour_pos: Vector2 = cdf_pos.lerp(p_geneva, cour_t)
			draw_line(cdf_pos, cour_pos, Color(0.42, 0.92, 1.0, 0.42), 1.4)
			_draw_chevron(cour_pos, (p_geneva - cdf_pos).normalized(), 6.5, Color(0.48, 0.96, 1.0))
			draw_string(font, cour_pos + Vector2(-46.0, -12.0), "CDF SWIFT-FOUR" if cour_t < 0.95 else "SWIFT-FOUR → HYPERED!", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.55, 0.98, 1.0))

		# Vaelor Hegemony Invasion Fleet arriving on 4.6 lm hyper-limit (Beat 4+)
		if beat_index >= 4:
			var vhn_start: Vector2 = _pt(Vector2(0.84, 0.36))
			var vhn_end: Vector2 = p_ash + Vector2(46.0, 16.0)
			var adv: float = clampf((float(beat_index - 4) + beat_elapsed * 0.06) / 6.0, 0.0, 1.0)
			var vhn_pos: Vector2 = vhn_start.lerp(vhn_end, adv)

			if beat_index == 4:
				var h_ring: float = 14.0 + fmod(beat_elapsed * 28.0, 48.0)
				draw_arc(vhn_pos, h_ring, 0.0, TAU, 36, Color(1.0, 0.28, 0.24, 0.80), 2.4)

			if beat_index >= 5 and beat_index < 10:
				draw_line(vhn_pos, p_ash, Color(0.98, 0.28, 0.26, 0.34), 1.4)

			_draw_fleet_cluster(vhn_pos, (p_ash - vhn_pos).normalized(), Color(0.98, 0.30, 0.28), 10)
			draw_string(font, vhn_pos + Vector2(-64.0, -24.0), "VHN INVASION FLEET  [2 BB · 3 BC · 4 CL · 10 DD]", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.44, 0.38))

			var lha_pos: Vector2 = vhn_pos + Vector2(36.0, 26.0)
			var lha_col: Color = Color(1.0, 0.46, 0.22) if beat_index >= 11 else Color(1.0, 0.76, 0.30)
			_draw_lha_cluster(lha_pos, lha_col)
			draw_string(font, lha_pos + Vector2(-28.0, 20.0), "4× VHN DOMINION LHAs", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, lha_col)

			# Missile waves: VHN Fleet + Hijacked ODP Ashfall-1 firing on Cinder Navy!
			if beat_index >= 6 and beat_index <= 7:
				_draw_missile_waves(vhn_pos, cdf_pos, total_time)
				_draw_missile_waves(vhn_pos, p_odp2, total_time + 0.30)
				_draw_missile_waves(p_odp1, cdf_pos, total_time + 0.55)
				_draw_cm_bursts(cdf_pos, vhn_pos, total_time)

			# Occupation landers pouring from Dominion LHAs onto Ashfall & ODP-2
			if beat_index >= 11:
				_draw_shuttle_stream(lha_pos, p_ash, total_time)
				_draw_shuttle_stream(vhn_pos, p_odp2, total_time + 0.3)

		# Final Strategic Crisis Banner
		if beat_index >= 12:
			var banner: Rect2 = Rect2(Vector2(20.0, size.y - 44.0), Vector2(size.x - 40.0, 30.0))
			draw_rect(banner, Color(0.34, 0.06, 0.06, 0.90), true)
			draw_rect(banner, Color(1.0, 0.34, 0.26, 0.94), false, 1.5)
			draw_string(font, Vector2(30.0, size.y - 24.0), "STRATEGIC ALERT: CINDER PUPPET REGIME INSTALLED  ·  MUTUAL DEFENSE CLAUSE TRIGGERED  ·  ALCYONE & CALEDON ENCIRCLED", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.84, 0.78))

	func _draw_gate(pos: Vector2, label: String, col: Color) -> void:
		var pts: PackedVector2Array = PackedVector2Array()
		for i in range(6):
			var a: float = float(i) * TAU / 6.0
			pts.append(pos + Vector2(cos(a), sin(a)) * 8.5)
		pts.append(pts[0])
		draw_polyline(pts, col, 1.8)
		draw_string(ThemeDB.fallback_font, pos + Vector2(-42.0, 20.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, col)

	func _draw_diamond(pos: Vector2, r: float, col: Color) -> void:
		var pts: PackedVector2Array = PackedVector2Array([
			pos + Vector2(0.0, -r),
			pos + Vector2(r, 0.0),
			pos + Vector2(0.0, r),
			pos + Vector2(-r, 0.0)
		])
		draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.38))
		pts.append(pts[0])
		draw_polyline(pts, col, 2.0)

	func _draw_chevron(pos: Vector2, dir: Vector2, sz: float, col: Color) -> void:
		var f: Vector2 = dir.normalized()
		var r: Vector2 = Vector2(-f.y, f.x)
		var pts: PackedVector2Array = PackedVector2Array([
			pos + f * sz,
			pos - f * sz * 0.7 + r * sz * 0.65,
			pos - f * sz * 0.35,
			pos - f * sz * 0.7 - r * sz * 0.65
		])
		draw_colored_polygon(pts, col)

	func _draw_fleet_cluster(center: Vector2, dir: Vector2, col: Color, count: int) -> void:
		for i in range(count):
			var ang: float = float(i) * 2.399
			var rad: float = 0.0 if i == 0 else (6.0 + sqrt(float(i)) * 5.0)
			_draw_chevron(center + Vector2(cos(ang), sin(ang)) * rad, dir, 6.0 if i == 0 else 4.0, col)

	func _draw_lha_cluster(center: Vector2, col: Color) -> void:
		for i in range(4):
			var p: Vector2 = center + Vector2(float(i) * 8.5 - 12.0, 0.0)
			draw_rect(Rect2(p - Vector2(2.6, 2.6), Vector2(5.2, 5.2)), col, true)

	func _draw_missile_waves(from_p: Vector2, to_p: Vector2, t: float) -> void:
		draw_line(from_p, to_p, Color(1.0, 0.24, 0.20, 0.24), 1.0)
		var dir: Vector2 = (to_p - from_p).normalized()
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		for w in range(4):
			var prog: float = fmod(t * 0.48 + float(w) * 0.25, 1.0)
			var base_p: Vector2 = from_p.lerp(to_p, prog)
			for s in range(-1, 2):
				var mp: Vector2 = base_p + perp * float(s) * (5.5 + prog * 4.5)
				draw_circle(mp, 2.6, Color(1.0, 0.36, 0.20))
				draw_line(mp, mp - dir * 9.0, Color(1.0, 0.32, 0.16, 0.72), 1.4)

	func _draw_cm_bursts(from_p: Vector2, toward_p: Vector2, t: float) -> void:
		var dir: Vector2 = (toward_p - from_p).normalized()
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		for k in range(3):
			var p: float = fmod(t * 0.90 + float(k) * 0.33, 1.0)
			var mp: Vector2 = from_p + dir * (9.0 + p * 36.0) + perp * float(k - 1) * 8.0
			draw_circle(mp, 2.0, Color(0.98, 0.84, 0.38))
			if p > 0.78:
				draw_arc(mp, (p - 0.78) * 28.0, 0.0, TAU, 14, Color(1.0, 0.82, 0.40, 0.80), 1.4)

	func _draw_shuttle_stream(from_p: Vector2, to_p: Vector2, t: float) -> void:
		draw_line(from_p, to_p, Color(1.0, 0.62, 0.24, 0.28), 1.2)
		var dir: Vector2 = (to_p - from_p).normalized()
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		for i in range(6):
			var p: float = fmod(t * 0.30 + float(i) * 0.166, 1.0)
			var sp: Vector2 = from_p.lerp(to_p, p) + perp * sin(float(i) * 2.1) * 4.5
			draw_circle(sp, 2.4, Color(1.0, 0.76, 0.30))


# ---------------------------------------------------------------------------
# Lifecycle & UI Construction
# ---------------------------------------------------------------------------
func set_standalone_mode(is_standalone: bool) -> void:
	_standalone_mode = is_standalone


func _ready() -> void:
	_vfx_rng.seed = 606712
	_build_audio()
	_build_ui()
	_build_3d_world()
	_advance_to_beat(0)


func _build_audio() -> void:
	_audio = BridgeAudioScript.new()
	add_child(_audio)
	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = "CIC_VOX" if AudioServer.get_bus_index("CIC_VOX") >= 0 else "Master"
	_voice_player.volume_db = -1.5
	_voice_player.finished.connect(_on_voice_finished)
	add_child(_voice_player)


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = COLOR_BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	var root_col: VBoxContainer = VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 10)
	margin.add_child(root_col)

	# --- TOP HEADER BAR ---
	var header: PanelContainer = PanelContainer.new()
	header.add_theme_stylebox_override("panel", _make_style(COLOR_PANEL, COLOR_VHN, 6, 8))
	root_col.add_child(header)

	var hrow: HBoxContainer = HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 12)
	header.add_child(hrow)

	var title_col: VBoxContainer = VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 2)
	hrow.add_child(title_col)

	var kicker: Label = _make_label("RNI CRISIS PLAYBACK  ·  STORY EVENT: THE COUP OF ASHFALL  ·  SOURCE: CDF SWIFT-FOUR & SUBSPACE INTERCEPTS", 10, COLOR_BROTHERHOOD)
	title_col.add_child(kicker)

	_act_label = _make_label("ACT I — THE COUP IN CALDERA CITY", 16, COLOR_TEXT)
	title_col.add_child(_act_label)

	_progress_label = _make_label("TRANSMISSION 1 / 14", 11, COLOR_AMBER)
	_progress_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hrow.add_child(_progress_label)

	_pause_btn = _make_button("PAUSE", COLOR_RANS)
	_pause_btn.pressed.connect(_toggle_pause)
	hrow.add_child(_pause_btn)

	_speed_btn = _make_button("1x", COLOR_AMBER)
	_speed_btn.pressed.connect(_toggle_speed)
	hrow.add_child(_speed_btn)

	var next_btn: Button = _make_button("NEXT ⏭", COLOR_MUTED)
	next_btn.pressed.connect(_skip_current_beat)
	hrow.add_child(next_btn)

	_mute_btn = _make_button("SFX: ON", COLOR_MUTED)
	_mute_btn.pressed.connect(_toggle_mute)
	hrow.add_child(_mute_btn)

	_continue_btn = _make_button("SKIP EVENT →", COLOR_VHN)
	_continue_btn.custom_minimum_size = Vector2(168.0, 32.0)
	_continue_btn.pressed.connect(_complete_and_exit)
	hrow.add_child(_continue_btn)

	# --- MAIN SPLIT BODY (HOLOTANK LEFT | 3D OPTICAL + VIDEO + RADIO RIGHT) ---
	var body_row: HBoxContainer = HBoxContainer.new()
	body_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_row.add_theme_constant_override("separation", 10)
	root_col.add_child(body_row)

	var tank_panel: PanelContainer = PanelContainer.new()
	tank_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tank_panel.size_flags_stretch_ratio = 1.12
	tank_panel.add_theme_stylebox_override("panel", _make_style(Color(0.022, 0.014, 0.020, 0.98), COLOR_EDGE, 6, 4))
	body_row.add_child(tank_panel)

	_holotank = CinderHolotankCanvas.new()
	_holotank.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_holotank.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tank_panel.add_child(_holotank)

	var right_col: VBoxContainer = VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 1.15
	right_col.add_theme_constant_override("separation", 10)
	body_row.add_child(right_col)

	# Right Top: Large 3D Optical Recon SubViewport + Subspace Video Overlay
	var cam_panel: PanelContainer = PanelContainer.new()
	cam_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cam_panel.size_flags_stretch_ratio = 1.72
	cam_panel.add_theme_stylebox_override("panel", _make_style(Color(0.016, 0.010, 0.014, 1.0), COLOR_EDGE, 6, 3))
	right_col.add_child(cam_panel)

	var cam_stack: Control = Control.new()
	cam_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cam_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cam_panel.add_child(cam_stack)

	var vpc: SubViewportContainer = SubViewportContainer.new()
	vpc.stretch = true
	vpc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cam_stack.add_child(vpc)

	_viewport_3d = SubViewport.new()
	_viewport_3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport_3d.msaa_3d = Viewport.MSAA_2X
	vpc.add_child(_viewport_3d)

	_video_clip = Control.new()
	_video_clip.clip_contents = true
	_video_clip.visible = false
	_video_clip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cam_stack.add_child(_video_clip)

	var v_bg: ColorRect = ColorRect.new()
	v_bg.color = Color(0.014, 0.010, 0.014, 1.0)
	v_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_video_clip.add_child(v_bg)

	_video_aspect = AspectRatioContainer.new()
	_video_aspect.ratio = 16.0 / 9.0
	_video_aspect.stretch_mode = AspectRatioContainer.STRETCH_COVER
	_video_aspect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_video_clip.add_child(_video_aspect)

	_video_player = VideoStreamPlayer.new()
	_video_player.expand = true
	_video_player.visible = false
	_video_player.volume_db = -80.0 # Audio routed through CIC_VOX _voice_player for crisp naval radio sync
	_video_player.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_video_player.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_video_aspect.add_child(_video_player)

	var cam_overlay: PanelContainer = PanelContainer.new()
	cam_overlay.position = Vector2(10.0, 8.0)
	cam_overlay.add_theme_stylebox_override("panel", _make_style(Color(0.024, 0.016, 0.022, 0.82), COLOR_EDGE, 4, 5))
	cam_stack.add_child(cam_overlay)
	_cam_caption_label = _make_label("OPTICAL DRONE 01 // CINDER SYSTEM", 10, COLOR_TDF)
	cam_overlay.add_child(_cam_caption_label)

	# Right Bottom: Radio Transmissions & Comms Log
	var comms_panel: PanelContainer = PanelContainer.new()
	comms_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	comms_panel.size_flags_stretch_ratio = 1.0
	comms_panel.add_theme_stylebox_override("panel", _make_style(COLOR_PANEL, COLOR_EDGE, 6, 10))
	right_col.add_child(comms_panel)

	var comms_col: VBoxContainer = VBoxContainer.new()
	comms_col.add_theme_constant_override("separation", 6)
	comms_panel.add_child(comms_col)

	comms_col.add_child(_make_label("INTERCEPTED RADIO & SUBSPACE VIDEO TRANSMISSIONS", 10, COLOR_MUTED))

	_active_box = PanelContainer.new()
	_active_box.add_theme_stylebox_override("panel", _make_style(Color(0.044, 0.026, 0.032, 0.96), COLOR_TDF, 5, 8))
	comms_col.add_child(_active_box)

	var active_v: VBoxContainer = VBoxContainer.new()
	active_v.add_theme_constant_override("separation", 3)
	_active_box.add_child(active_v)

	_active_speaker_label = _make_label("", 11, COLOR_TDF)
	active_v.add_child(_active_speaker_label)
	_active_line_label = _make_label("", 12, COLOR_TEXT, true)
	active_v.add_child(_active_line_label)

	_transcript_scroll = ScrollContainer.new()
	_transcript_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	comms_col.add_child(_transcript_scroll)

	_transcript_box = VBoxContainer.new()
	_transcript_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_transcript_box.add_theme_constant_override("separation", 5)
	_transcript_scroll.add_child(_transcript_box)


# ---------------------------------------------------------------------------
# 3D Optical Recon Scene, Red-Dwarf Ashfall Shaders & Articulated PDS Director
# ---------------------------------------------------------------------------
func _build_3d_world() -> void:
	_world_3d = Node3D.new()
	_viewport_3d.add_child(_world_3d)

	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky: Sky = Sky.new()
	var sky_mat: ShaderMaterial = ShaderMaterial.new()
	sky_mat.shader = Shader.new()
	sky_mat.shader.code = CINDER_SKY_SHADER
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.34, 0.22, 0.20)
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.90
	env.glow_bloom = 0.36

	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	_world_3d.add_child(we)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.64, 0.46)
	sun.light_energy = 2.7
	sun.rotation_degrees = Vector3(-18.0, 42.0, 0.0)
	_world_3d.add_child(sun)

	var rim: DirectionalLight3D = DirectionalLight3D.new()
	rim.light_color = Color(0.42, 0.56, 0.88)
	rim.light_energy = 0.78
	rim.rotation_degrees = Vector3(24.0, -138.0, 0.0)
	_world_3d.add_child(rim)

	_camera_3d = Camera3D.new()
	_camera_3d.fov = 44.0
	_camera_3d.far = 5000.0
	_world_3d.add_child(_camera_3d)

	_stage_root = Node3D.new()
	_world_3d.add_child(_stage_root)

	_fx_container = Node3D.new()
	_world_3d.add_child(_fx_container)


func _make_ashfall_planet(radius: float) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 48
	sm.rings = 28
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = ASHFALL_PLANET_SHADER
	sm.material = mat
	mi.mesh = sm
	return mi


func _register_pd_turrets(built: Dictionary) -> void:
	for pt in built.get("pd_turrets", []):
		if pt is Node3D:
			_stage_pd_turrets.append(pt as Node3D)


func _attach_sidewall(ship_root: Node3D, offset: Vector3) -> void:
	var sw: MeshInstance3D = ShipMeshBuilder.create_sidewall_shield(offset)
	if sw != null:
		ship_root.add_child(sw)
		_stage_sidewalls.append(sw)


func _spawn_fireball(pos: Vector3, max_radius: float, lifetime: float = 1.1, is_blue: bool = false) -> void:
	if _fx_container == null:
		return
	var mi: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 20
	sm.rings = 14
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = FIREBALL_SHADER
	if is_blue:
		mat.set_shader_parameter("core_color", Color(0.92, 0.98, 1.0, 1.0))
		mat.set_shader_parameter("mid_color", Color(0.24, 0.82, 1.0, 1.0))
		mat.set_shader_parameter("edge_color", Color(0.06, 0.22, 0.55, 1.0))
	mat.set_shader_parameter("seed_offset", _vfx_rng.randf_range(0.0, 40.0))
	sm.material = mat
	mi.mesh = sm
	mi.position = pos
	mi.scale = Vector3.ONE * 0.25
	_fx_container.add_child(mi)
	_active_fx.append({
		"node": mi,
		"mat": mat,
		"kind": "FIREBALL",
		"max_r": max_radius,
		"age": 0.0,
		"lifetime": lifetime
	})


func _spawn_shockwave(pos: Vector3, max_radius: float, col: Color, lifetime: float = 0.85) -> void:
	if _fx_container == null:
		return
	var mi: MeshInstance3D = MeshInstance3D.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = 0.82
	tm.outer_radius = 1.0
	tm.rings = 24
	tm.ring_segments = 12
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = SHOCKWAVE_SHADER
	mat.set_shader_parameter("ring_color", col)
	tm.material = mat
	mi.mesh = tm
	mi.position = pos
	mi.rotation_degrees = Vector3(_vfx_rng.randf_range(-40.0, 40.0), _vfx_rng.randf_range(0.0, 180.0), _vfx_rng.randf_range(-40.0, 40.0))
	mi.scale = Vector3.ONE * 0.35
	_fx_container.add_child(mi)
	_active_fx.append({
		"node": mi,
		"mat": mat,
		"kind": "SHOCKWAVE",
		"max_r": max_radius,
		"age": 0.0,
		"lifetime": lifetime
	})


func _spawn_railgun_tracer(origin: Vector3, target: Vector3, color: Color) -> void:
	if _fx_container == null:
		return
	var slug: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(_vfx_rng.randf_range(1.4, 2.6), 0.045, 0.045)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.95)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.8
	box.material = mat
	slug.mesh = box
	slug.position = origin
	var dir: Vector3 = (target - origin).normalized()
	if dir.length_squared() > 0.01:
		slug.look_at_from_position(origin, target, Vector3.UP)
		slug.rotate_object_local(Vector3.UP, PI * 0.5)
	_fx_container.add_child(slug)
	_active_fx.append({
		"node": slug,
		"kind": "TRACER",
		"vel": dir * 240.0,
		"age": 0.0,
		"lifetime": 0.24
	})


func _fire_pds_turrets(aim_points: Array[Vector3], tracer_color: Color) -> void:
	if _stage_pd_turrets.is_empty() or aim_points.is_empty():
		return
	for turret in _stage_pd_turrets:
		if not is_instance_valid(turret) or not turret.is_visible_in_tree():
			continue
		var target_pt: Vector3 = aim_points[_vfx_rng.randi() % aim_points.size()] + Vector3(
			_vfx_rng.randf_range(-2.4, 2.4),
			_vfx_rng.randf_range(-1.8, 1.8),
			_vfx_rng.randf_range(-2.4, 2.4)
		)
		var turret_pos: Vector3 = turret.global_position
		var to_target: Vector3 = target_pt - turret_pos
		var pitch_node: Node3D = turret.get_node_or_null("PitchPivot") as Node3D
		if to_target.length_squared() > 0.01:
			var parent_3d: Node3D = turret.get_parent() as Node3D
			var local_dir: Vector3 = (parent_3d.global_transform.basis.inverse() * to_target).normalized() if parent_3d != null else to_target.normalized()
			turret.rotation.y = lerp_angle(turret.rotation.y, atan2(-local_dir.z, local_dir.x), 0.55)
			if pitch_node != null:
				var horiz: float = maxf(0.01, sqrt(local_dir.x * local_dir.x + local_dir.z * local_dir.z))
				pitch_node.rotation.z = lerpf(pitch_node.rotation.z, clampf(atan2(local_dir.y, horiz), -0.10, 0.25), 0.55)

		var muzzle: Node3D = turret.find_child("MuzzlePoint", true, false) as Node3D
		var flash: Node = turret.find_child("MuzzleFlash", true, false)
		var fire_now: bool = _vfx_rng.randf() < 0.85
		if flash != null:
			flash.visible = fire_now
		if fire_now:
			var muzzle_pos: Vector3 = muzzle.global_position if muzzle != null else (turret_pos + Vector3(0.0, 0.15, 0.0))
			if pitch_node != null:
				var rest_x: float = float(pitch_node.get_meta("rest_x", pitch_node.position.x))
				if not pitch_node.has_meta("rest_x"):
					pitch_node.set_meta("rest_x", rest_x)
				pitch_node.position.x = rest_x - 0.09
			_spawn_railgun_tracer(muzzle_pos, target_pt, tracer_color)


func _recover_pds_recoil(dt: float) -> void:
	for t in _stage_pd_turrets:
		if not is_instance_valid(t):
			continue
		var pitch_node: Node3D = t.get_node_or_null("PitchPivot") as Node3D
		if pitch_node != null and pitch_node.has_meta("rest_x"):
			pitch_node.position.x = lerpf(pitch_node.position.x, float(pitch_node.get_meta("rest_x")), minf(1.0, dt * 18.0))


func _pulse_sidewalls(intensity: float) -> void:
	for sw in _stage_sidewalls:
		if is_instance_valid(sw) and sw.mesh != null and sw.mesh.material is ShaderMaterial:
			(sw.mesh.material as ShaderMaterial).set_shader_parameter("impact_pulse", intensity)


func _update_active_fx(dt: float) -> void:
	var keep: Array[Dictionary] = []
	for fx in _active_fx:
		var node: Node3D = fx.get("node", null)
		if node == null or not is_instance_valid(node):
			continue
		fx["age"] = float(fx["age"]) + dt
		var life: float = float(fx["lifetime"])
		if float(fx["age"]) >= life:
			node.queue_free()
			continue
		var prog: float = clampf(float(fx["age"]) / life, 0.0, 1.0)
		var kind: String = str(fx["kind"])
		if kind == "TRACER":
			node.position += (fx["vel"] as Vector3) * dt
		elif kind == "FIREBALL":
			var r: float = lerpf(0.4, float(fx["max_r"]), pow(prog, 0.45))
			node.scale = Vector3.ONE * r
			(fx["mat"] as ShaderMaterial).set_shader_parameter("progress", prog)
		elif kind == "SHOCKWAVE":
			var r2: float = lerpf(0.6, float(fx["max_r"]), pow(prog, 0.55))
			node.scale = Vector3.ONE * r2
			(fx["mat"] as ShaderMaterial).set_shader_parameter("progress", prog)
		keep.append(fx)
	_active_fx = keep


func _orient_ship_along_velocity(node: Node3D, vel: Vector3, bank_rad: float = 0.0) -> void:
	if node == null or vel.length_squared() < 0.0001:
		return
	var fwd: Vector3 = vel.normalized()
	var world_up: Vector3 = Vector3.UP
	if absf(fwd.dot(world_up)) > 0.96:
		world_up = Vector3.FORWARD
	var right_z: Vector3 = fwd.cross(world_up).normalized()
	var up_y: Vector3 = right_z.cross(fwd).normalized()
	var b: Basis = Basis(fwd, up_y, right_z)
	if absf(bank_rad) > 0.001:
		b = b.rotated(fwd, bank_rad)
	var cur_scale: Vector3 = node.scale
	node.basis = b.scaled(cur_scale)


func _bezier_pos(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, u: float) -> Vector3:
	var inv: float = 1.0 - u
	return inv * inv * inv * p0 + 3.0 * inv * inv * u * p1 + 3.0 * inv * u * u * p2 + u * u * u * p3


func _bezier_tan(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, u: float) -> Vector3:
	var inv: float = 1.0 - u
	return 3.0 * inv * inv * (p1 - p0) + 6.0 * inv * u * (p2 - p1) + 3.0 * u * u * (p3 - p2)


func _switch_3d_stage(stage_id: String) -> void:
	if stage_id == _current_cam_stage:
		return
	_current_cam_stage = stage_id
	_stage_time = 0.0
	_pd_burst_timer = 0.0
	_explosion_timer = 0.0
	_cam_shake = 0.0
	_stage_actors.clear()
	_stage_pd_turrets.clear()
	_stage_sidewalls.clear()
	_active_fx.clear()
	for c in _stage_root.get_children():
		c.queue_free()
	for fx_c in _fx_container.get_children():
		fx_c.queue_free()

	if DisplayServer.get_name().to_lower().contains("headless"):
		return

	match stage_id:
		"ASHFALL_COUP":
			# Tidally locked Ashfall + ODP Ashfall-1 seized by Brotherhood militants + high-speed LAC attack runs & interceptors
			var ashfall: MeshInstance3D = _make_ashfall_planet(175.0)
			ashfall.position = Vector3(-140.0, -78.0, -320.0)
			_stage_root.add_child(ashfall)

			var odp_d: Dictionary = ShipMeshBuilder.build_ods_ironwatch()
			var odp_root: Node3D = odp_d["root"]
			odp_root.position = Vector3(-42.0, 6.0, -54.0)
			odp_root.scale = Vector3.ONE * 0.82
			_stage_root.add_child(odp_root)
			_register_pd_turrets(odp_d)

			# Loyalist patrol corvette holding defensive screen off Ashfall-1
			var patrol: Node3D = ShipMeshBuilder.build_ksdf_corvette("CDF-03")["root"]
			patrol.position = Vector3(-6.0, -8.0, -14.0)
			_orient_ship_along_velocity(patrol, Vector3(0.85, 0.15, 0.50))
			_stage_root.add_child(patrol)

			# Two tactical Ash-Wasp LAC flights on 3D cubic-Bezier attack/intercept runs (nose-first + banking into turns!)
			var lacs: Array = []
			for i in range(8):
				var lac: Node3D = ShipMeshBuilder.build_tdf_lac()["root"]
				lac.scale = Vector3.ONE * 1.45
				var is_raider: bool = (i < 4)
				var slot: int = i % 4
				var form_off: Vector3 = Vector3(float(slot) * -5.2, float((slot % 2) * 2 - 1) * 2.6, float(slot - 1.5) * 4.4)
				var p0: Vector3
				var p1: Vector3
				var p2: Vector3
				var p3: Vector3
				if is_raider:
					# Brotherhood assault flight diving past ODP Ashfall-1 toward Caldera City on Ashfall
					p0 = Vector3(88.0, 32.0, 46.0) + form_off
					p1 = Vector3(18.0, 14.0, 6.0) + form_off
					p2 = Vector3(-36.0, -6.0, -34.0) + form_off
					p3 = Vector3(-118.0, -38.0, -142.0) + form_off
				else:
					# Loyalist interceptor flight scrambling across ODP Ashfall-1 to engage the raiders
					p0 = Vector3(-76.0, -20.0, 40.0) + form_off
					p1 = Vector3(-12.0, 10.0, 14.0) + form_off
					p2 = Vector3(28.0, 16.0, -22.0) + form_off
					p3 = Vector3(96.0, -6.0, -76.0) + form_off
				var start_u: float = fmod(float(slot) * 0.065 + (0.12 if is_raider else 0.38), 1.0)
				lac.position = _bezier_pos(p0, p1, p2, p3, start_u)
				_orient_ship_along_velocity(lac, _bezier_tan(p0, p1, p2, p3, start_u), 0.35 if is_raider else -0.32)
				_stage_root.add_child(lac)
				lacs.append({
					"node": lac,
					"p0": p0, "p1": p1, "p2": p2, "p3": p3,
					"u": start_u,
					"speed": 0.105 if is_raider else 0.118,
					"bank": 0.38 if is_raider else -0.34
				})
			_stage_actors["lacs"] = lacs
			_stage_actors["patrol"] = patrol
			_stage_actors["odp"] = odp_root

		"LOYALIST_RALLY":
			# Loyalist Cinder Defense Flotilla (corvettes, patrol destroyers & loyalist LACs) rallying over Ashfall
			var ashfall: MeshInstance3D = _make_ashfall_planet(165.0)
			ashfall.position = Vector3(110.0, -88.0, -290.0)
			_stage_root.add_child(ashfall)

			var kcv1: Node3D = ShipMeshBuilder.build_ksdf_corvette("CDF-01")["root"]
			kcv1.position = Vector3(-8.0, 2.0, 8.0)
			_stage_root.add_child(kcv1)
			var kcv2: Node3D = ShipMeshBuilder.build_ksdf_corvette("CDF-02")["root"]
			kcv2.position = Vector3(-22.0, -6.0, 24.0)
			_stage_root.add_child(kcv2)
			var pkt: Node3D = ShipMeshBuilder.build_rans_fast_picket("SWF-04")["root"]
			pkt.position = Vector3(14.0, 7.0, -6.0)
			_stage_root.add_child(pkt)

			var escorts: Array = [kcv1, kcv2, pkt]
			for i in range(6):
				var lac: Node3D = ShipMeshBuilder.build_tdf_lac()["root"]
				lac.scale = Vector3.ONE * 1.4
				lac.position = Vector3(6.0 + float(i % 3) * 10.0, float((i / 3) - 0.5) * 9.0, -16.0 + float(i) * 7.0)
				_stage_root.add_child(lac)
				escorts.append(lac)
			_stage_actors["ships"] = escorts

		"HEGEMONY_ARRIVAL":
			# Massive VHN invasion fleet tearing out of hyperspace right on Cinder's 4.6 lm hyper-limit!
			var bb1: Node3D = ShipMeshBuilder.build_vaelor_battleship()["root"]
			bb1.position = Vector3(-12.0, 4.0, -12.0)
			_stage_root.add_child(bb1)
			var bb2: Node3D = ShipMeshBuilder.build_vaelor_battleship()["root"]
			bb2.position = Vector3(-28.0, -7.0, 18.0)
			_stage_root.add_child(bb2)
			var bc1: Node3D = ShipMeshBuilder.build_vaelor_battlecruiser()["root"]
			bc1.position = Vector3(8.0, -4.0, -26.0)
			_stage_root.add_child(bc1)
			var bc2: Node3D = ShipMeshBuilder.build_vaelor_battlecruiser()["root"]
			bc2.position = Vector3(6.0, 11.0, 12.0)
			_stage_root.add_child(bc2)
			var lha1: Node3D = ShipMeshBuilder.build_vaelor_lha()["root"]
			lha1.position = Vector3(-60.0, 12.0, 6.0)
			_stage_root.add_child(lha1)
			var lha2: Node3D = ShipMeshBuilder.build_vaelor_lha()["root"]
			lha2.position = Vector3(-72.0, -9.0, -18.0)
			_stage_root.add_child(lha2)

			_spawn_shockwave(Vector3(-12.0, 3.0, -10.0), 44.0, Color(1.0, 0.30, 0.22, 1.0), 1.65)
			_spawn_shockwave(Vector3(-28.0, -6.0, 16.0), 40.0, Color(1.0, 0.34, 0.24, 1.0), 1.85)
			_spawn_fireball(Vector3(-18.0, 0.0, 0.0), 22.0, 1.35, false)
			_cam_shake = 0.72
			_stage_actors["fleet"] = [bb1, bb2, bc1, bc2, lha1, lha2]

		"CINDER_NAVY_FALL":
			# Desperate 360-degree battle: weak Cinder Navy corvettes + Ash-Wasp LACs overwhelmed by VHN Scythe salvos
			var kcv1_d: Dictionary = ShipMeshBuilder.build_ksdf_corvette("CDF-01")
			var kcv1: Node3D = kcv1_d["root"]
			kcv1.position = Vector3(-4.0, 1.0, 2.0)
			_stage_root.add_child(kcv1)
			_register_pd_turrets(kcv1_d)
			_attach_sidewall(kcv1, Vector3(0.0, 0.1, 4.2))

			var kcv2_d: Dictionary = ShipMeshBuilder.build_ksdf_corvette("CDF-02")
			var kcv2: Node3D = kcv2_d["root"]
			kcv2.position = Vector3(10.0, -7.0, 14.0)
			_stage_root.add_child(kcv2)
			_register_pd_turrets(kcv2_d)

			var dd1_d: Dictionary = ShipMeshBuilder.build_republic_destroyer("CDF-05")
			var dd1: Node3D = dd1_d["root"]
			dd1.position = Vector3(-14.0, 8.0, -14.0)
			_stage_root.add_child(dd1)
			_register_pd_turrets(dd1_d)

			var courier: Node3D = ShipMeshBuilder.build_rans_fast_picket("SWF-04")["root"]
			courier.position = Vector3(-18.0, -4.0, 12.0)
			_orient_ship_along_velocity(courier, Vector3(-1.0, 0.14, 0.28))
			_stage_root.add_child(courier)

			var lacs: Array = []
			for i in range(6):
				var lac: Node3D = ShipMeshBuilder.build_tdf_lac()["root"]
				lac.scale = Vector3.ONE * 1.4
				var base_p: Vector3 = Vector3(14.0 + float(i % 3) * 6.0, float((i / 3) - 0.5) * 10.0, -10.0 + float(i) * 4.5)
				lac.position = base_p
				_stage_root.add_child(lac)
				lacs.append({"node": lac, "base": base_p, "phase": float(i) * 1.15})

			var incoming: Array = []
			for i in range(18):
				var m: Node3D = ShipMeshBuilder.build_3d_missile("VAELOR_SCYTHE_STAGE2")
				m.scale = Vector3.ONE * 1.55
				m.rotation_degrees = Vector3(0.0, 180.0, 0.0)
				m.position = Vector3(54.0 + float(i) * 6.5, _vfx_rng.randf_range(-10.0, 10.0), _vfx_rng.randf_range(-16.0, 16.0))
				_stage_root.add_child(m)
				incoming.append(m)

			var cms: Array = []
			for j in range(10):
				var cm: Node3D = ShipMeshBuilder.build_3d_missile("TDF_FRONTIER" if j % 2 == 0 else "COUNTER_MISSILE")
				cm.scale = Vector3.ONE * 1.35
				cm.position = Vector3(4.0 + float(j % 4) * 3.8, _vfx_rng.randf_range(-6.0, 6.0), _vfx_rng.randf_range(-10.0, 10.0))
				_stage_root.add_child(cm)
				cms.append(cm)

			_stage_actors["defenders"] = [kcv1, kcv2, dd1]
			_stage_actors["courier"] = courier
			_stage_actors["lacs"] = lacs
			_stage_actors["incoming"] = incoming
			_stage_actors["cms"] = cms
			_stage_actors["courier_jumped"] = false

		"OCCUPATION_ORBIT":
			# VHN Dominion LHAs & Battleships orbiting red-lit Ashfall deploying occupation landers
			var ashfall: MeshInstance3D = _make_ashfall_planet(168.0)
			ashfall.position = Vector3(26.0, -148.0, -155.0)
			_stage_root.add_child(ashfall)

			var lha1: Node3D = ShipMeshBuilder.build_vaelor_lha()["root"]
			lha1.position = Vector3(0.0, 6.0, 0.0)
			_stage_root.add_child(lha1)
			var lha2: Node3D = ShipMeshBuilder.build_vaelor_lha()["root"]
			lha2.position = Vector3(-36.0, 13.0, -24.0)
			_stage_root.add_child(lha2)
			var bb1: Node3D = ShipMeshBuilder.build_vaelor_battleship()["root"]
			bb1.position = Vector3(38.0, 10.0, -32.0)
			_stage_root.add_child(bb1)

			var landers: Array = []
			var bays: Array[Vector3] = [
				Vector3(-4.0, 2.5, 0.0), Vector3(2.0, 2.5, 2.0), Vector3(-2.0, 2.5, -2.5),
				Vector3(-36.0, 9.5, -24.0)
			]
			for i in range(16):
				var ld: Node3D = ShipMeshBuilder.build_vaelor_assault_lander()["root"]
				ld.scale = Vector3.ONE * 0.78
				var bay: Vector3 = bays[i % bays.size()]
				var phase: float = float(i) / 16.0
				ld.position = bay + Vector3(phase * 14.0, -phase * 46.0, -phase * 40.0)
				ld.rotation_degrees = Vector3(-28.0, -22.0 + float(i % 3) * 8.0, 0.0)
				_stage_root.add_child(ld)
				landers.append({"node": ld, "bay": bay, "prog": phase, "spread": Vector3(float((i % 5) - 2) * 3.0, 0.0, float((i % 3) - 1) * 3.0)})
			_stage_actors["landers"] = landers

		"STRATEGIC_OUTLOOK":
			# Somber high-orbit lockdown of Ashfall by Hegemony warships under red-dwarf glow
			var ashfall: MeshInstance3D = _make_ashfall_planet(150.0)
			ashfall.position = Vector3(34.0, -80.0, -210.0)
			_stage_root.add_child(ashfall)

			var bb1: Node3D = ShipMeshBuilder.build_vaelor_battleship()["root"]
			bb1.position = Vector3(-16.0, 4.0, -8.0)
			bb1.rotation_degrees = Vector3(0.0, -16.0, 0.0)
			_stage_root.add_child(bb1)
			var bb2: Node3D = ShipMeshBuilder.build_vaelor_battleship()["root"]
			bb2.position = Vector3(24.0, -4.0, -34.0)
			bb2.rotation_degrees = Vector3(0.0, -22.0, 0.0)
			_stage_root.add_child(bb2)
			var bc1: Node3D = ShipMeshBuilder.build_vaelor_battlecruiser()["root"]
			bc1.position = Vector3(-32.0, -10.0, -44.0)
			_stage_root.add_child(bc1)
			var lha1: Node3D = ShipMeshBuilder.build_vaelor_lha()["root"]
			lha1.position = Vector3(4.0, 14.0, -52.0)
			_stage_root.add_child(lha1)


func _apply_camera_with_shake(pos: Vector3, target: Vector3, dt: float) -> void:
	_cam_shake = maxf(0.0, _cam_shake - dt * 1.8)
	var shake_off: Vector3 = Vector3.ZERO
	if _cam_shake > 0.01:
		shake_off = Vector3(
			_vfx_rng.randf_range(-_cam_shake, _cam_shake),
			_vfx_rng.randf_range(-_cam_shake, _cam_shake),
			_vfx_rng.randf_range(-_cam_shake, _cam_shake)
		) * 0.85
	_camera_3d.position = pos + shake_off
	_camera_3d.look_at(target, Vector3.UP)


func _update_3d_stage(dt: float) -> void:
	if DisplayServer.get_name().to_lower().contains("headless") or _camera_3d == null:
		return
	_stage_time += dt
	var t: float = _stage_time
	_update_active_fx(dt)
	_recover_pds_recoil(dt)

	match _current_cam_stage:
		"ASHFALL_COUP":
			var ang: float = 0.35 + t * 0.08
			_apply_camera_with_shake(
				Vector3(-10.0 + cos(ang) * 96.0, 22.0 + sin(t * 0.28) * 5.0, -12.0 + sin(ang) * 96.0),
				Vector3(-18.0, 2.0, -24.0),
				dt
			)
			var aim_pts: Array[Vector3] = []
			for item in _stage_actors.get("lacs", []):
				var ln: Node3D = item["node"]
				var u: float = fmod(float(item["u"]) + dt * float(item["speed"]), 1.0)
				item["u"] = u
				var p0: Vector3 = item["p0"]
				var p1: Vector3 = item["p1"]
				var p2: Vector3 = item["p2"]
				var p3: Vector3 = item["p3"]
				ln.position = _bezier_pos(p0, p1, p2, p3, u)
				var vel_tan: Vector3 = _bezier_tan(p0, p1, p2, p3, u)
				var bank_amt: float = float(item["bank"]) * sin(u * PI)
				_orient_ship_along_velocity(ln, vel_tan, bank_amt)
				aim_pts.append(ln.position)
			if _beat_index >= 1:
				_pd_burst_timer -= dt
				if _pd_burst_timer <= 0.0:
					_pd_burst_timer = 0.14
					_fire_pds_turrets(aim_pts, Color(1.0, 0.44, 0.18))
				_explosion_timer -= dt
				if _explosion_timer <= 0.0:
					_explosion_timer = _vfx_rng.randf_range(1.6, 2.8)
					var bp: Vector3 = Vector3(_vfx_rng.randf_range(-12.0, 24.0), _vfx_rng.randf_range(-6.0, 8.0), _vfx_rng.randf_range(-18.0, 18.0))
					_spawn_fireball(bp, 4.8, 0.85, false)
					_spawn_shockwave(bp, 9.0, Color(1.0, 0.48, 0.18, 1.0), 0.7)

		"LOYALIST_RALLY":
			var ang2: float = 0.50 + t * 0.12
			_apply_camera_with_shake(
				Vector3(cos(ang2) * 54.0, 13.0 + sin(t * 0.35) * 3.5, sin(ang2) * 54.0),
				Vector3(-2.0, 0.0, 4.0),
				dt
			)
			for ship in _stage_actors.get("ships", []):
				(ship as Node3D).position.x += dt * 1.8

		"HEGEMONY_ARRIVAL":
			_apply_camera_with_shake(
				Vector3(40.0 - t * 0.9, 14.0, 44.0 - t * 0.7),
				Vector3(-18.0, 0.0, -4.0),
				dt
			)
			for ship in _stage_actors.get("fleet", []):
				(ship as Node3D).position.x += dt * 3.0

		"CINDER_NAVY_FALL":
			var focus_pt: Vector3 = Vector3(-2.0, 0.5, 2.0)
			var orbit_ang: float = 0.45 + t * 0.34
			var orbit_r: float = 34.0 + sin(t * 0.42) * 4.5
			var cam_y: float = 9.0 + sin(t * 0.52) * 4.0
			_apply_camera_with_shake(
				focus_pt + Vector3(cos(orbit_ang) * orbit_r, cam_y, sin(orbit_ang) * orbit_r),
				focus_pt,
				dt
			)

			var aim_pts2: Array[Vector3] = []
			for m in _stage_actors.get("incoming", []):
				var mn: Node3D = m
				mn.position.x -= dt * 34.0
				aim_pts2.append(mn.position)
				if mn.position.x < 10.0 and mn.position.x > -24.0 and _vfx_rng.randf() < dt * 2.5:
					var is_sw_hit: bool = mn.position.x < 8.0 and _vfx_rng.randf() < 0.42
					_spawn_fireball(mn.position, _vfx_rng.randf_range(4.2, 8.2), 0.95, is_sw_hit)
					_spawn_shockwave(mn.position, _vfx_rng.randf_range(7.0, 13.5), Color(0.95, 0.78, 0.34, 1.0) if is_sw_hit else Color(1.0, 0.52, 0.20, 1.0), 0.72)
					if is_sw_hit:
						_pulse_sidewalls(1.9)
					_cam_shake = maxf(_cam_shake, 0.68)
					mn.position = Vector3(58.0 + _vfx_rng.randf_range(0.0, 26.0), _vfx_rng.randf_range(-10.0, 10.0), _vfx_rng.randf_range(-16.0, 16.0))
				elif mn.position.x < -28.0:
					mn.position = Vector3(60.0 + _vfx_rng.randf_range(0.0, 24.0), _vfx_rng.randf_range(-10.0, 10.0), _vfx_rng.randf_range(-16.0, 16.0))

			for cm in _stage_actors.get("cms", []):
				var cn: Node3D = cm
				cn.position.x += dt * 34.0
				if cn.position.x > 46.0:
					_spawn_fireball(cn.position, 3.4, 0.55, false)
					cn.position = Vector3(4.0, _vfx_rng.randf_range(-6.0, 6.0), _vfx_rng.randf_range(-10.0, 10.0))

			_pd_burst_timer -= dt
			if _pd_burst_timer <= 0.0:
				_pd_burst_timer = 0.08
				_fire_pds_turrets(aim_pts2, Color(0.98, 0.84, 0.38))

			_explosion_timer -= dt
			if _explosion_timer <= 0.0:
				_explosion_timer = _vfx_rng.randf_range(1.0, 1.8)
				var hit_c: Vector3 = Vector3(_vfx_rng.randf_range(-14.0, 14.0), _vfx_rng.randf_range(-6.0, 8.0), _vfx_rng.randf_range(-14.0, 14.0))
				_spawn_fireball(hit_c, _vfx_rng.randf_range(6.8, 11.0), 1.2, false)
				_spawn_shockwave(hit_c, _vfx_rng.randf_range(12.0, 20.0), Color(1.0, 0.48, 0.16, 1.0), 0.90)
				_cam_shake = maxf(_cam_shake, 0.92)

			# Loyalist Ash-Wasp LACs weaving forward on evasive intercept screen
			for item in _stage_actors.get("lacs", []):
				var ln_def: Node3D = item["node"]
				var base_p: Vector3 = item["base"]
				var ph: float = float(item["phase"])
				var dy: float = sin(t * 1.6 + ph) * 3.4
				var dz: float = cos(t * 1.3 + ph) * 4.2
				ln_def.position = base_p + Vector3(0.0, dy, dz)
				var ev_vel: Vector3 = Vector3(14.0, cos(t * 1.6 + ph) * 5.4, -sin(t * 1.3 + ph) * 5.4)
				_orient_ship_along_velocity(ln_def, ev_vel, clampf(-ev_vel.z * 0.07, -0.45, 0.45))

			# Courier Swift-Four flashes into cyan-white Hyper-Out on Beat 9 (index 8)!
			var courier: Node3D = _stage_actors.get("courier", null)
			if courier != null and is_instance_valid(courier):
				if _beat_index >= 8 and not bool(_stage_actors.get("courier_jumped", false)):
					_stage_actors["courier_jumped"] = true
					_spawn_fireball(courier.position, 10.5, 1.05, true)
					_spawn_shockwave(courier.position, 22.0, Color(0.38, 0.94, 1.0, 1.0), 1.15)
					courier.visible = false
				elif courier.visible:
					var esc_vel: Vector3 = Vector3(-4.2, 0.6, 1.2)
					courier.position += esc_vel * dt
					_orient_ship_along_velocity(courier, esc_vel)

		"OCCUPATION_ORBIT":
			var orbit_ang2: float = -0.70 + t * 0.32
			var orbit_r2: float = 46.0 + sin(t * 0.3) * 5.0
			var cam_pos: Vector3 = Vector3(cos(orbit_ang2) * orbit_r2, 15.0 + sin(t * 0.45) * 4.5, sin(orbit_ang2) * orbit_r2)
			_apply_camera_with_shake(cam_pos, Vector3(0.0, 1.0, -4.0), dt)

			for item in _stage_actors.get("landers", []):
				var ln2: Node3D = item["node"]
				item["prog"] = float(item["prog"]) + dt * 0.085
				if float(item["prog"]) >= 1.0:
					item["prog"] = 0.0
				var p: float = float(item["prog"])
				var bay: Vector3 = item["bay"]
				var spread: Vector3 = item["spread"]
				ln2.position = bay + Vector3(p * 18.0, -pow(p, 1.25) * 62.0, -p * 48.0) + spread * p

		"STRATEGIC_OUTLOOK":
			_apply_camera_with_shake(
				Vector3(-42.0 + t * 0.85, 13.0, 38.0 + t * 0.35),
				Vector3(8.0, -14.0, -48.0),
				dt
			)


# ---------------------------------------------------------------------------
# Playback Sequencer & Voice/Video Synchronization
# ---------------------------------------------------------------------------
func _process(delta: float) -> void:
	if _paused or _finished:
		return
	var dt: float = delta * _speed
	_total_time += dt
	_beat_elapsed += dt

	if _video_player != null and _video_player.visible and _video_aspect != null:
		var vtex: Texture2D = _video_player.get_video_texture()
		if vtex != null:
			var vsz: Vector2 = vtex.get_size()
			if vsz.x > 1.0 and vsz.y > 1.0:
				var native_ratio: float = vsz.x / vsz.y
				if absf(_video_aspect.ratio - native_ratio) > 0.005:
					_video_aspect.ratio = native_ratio

	var cur_act: int = int(STORY_BEATS[clampi(_beat_index, 0, STORY_BEATS.size() - 1)]["act"])
	if _holotank != null:
		_holotank.beat_index = maxi(0, _beat_index)
		_holotank.beat_elapsed = _beat_elapsed
		_holotank.total_time = _total_time
		_holotank.act = cur_act

	if _audio != null and _audio.has_method("set_tension_level"):
		var target_tension: float = 0.0
		match cur_act:
			1: target_tension = 0.48
			2: target_tension = 0.62
			3: target_tension = 0.88
			4: target_tension = 1.0
			5: target_tension = 0.56
			6: target_tension = 0.72
		_audio.set_tension_level(target_tension, dt)

	if _active_box != null and cur_act >= 3 and cur_act <= 4:
		var pulse: float = 0.5 + 0.5 * sin(_total_time * (7.5 if cur_act == 4 else 4.5))
		var border_col: Color = COLOR_VHN.lerp(COLOR_AMBER, 0.35 * (1.0 - pulse))
		_active_box.add_theme_stylebox_override("panel", _make_style(Color(0.065 * pulse + 0.025, 0.018, 0.026, 0.96), border_col, 5, 8))

	_update_3d_stage(dt)

	if _beat_index < 0 or _beat_index >= STORY_BEATS.size():
		return
	var beat: Dictionary = STORY_BEATS[_beat_index]
	var fallback_dur: float = float(beat.get("fallback_dur", 12.0))
	var post_hold: float = float(beat.get("post_hold", 1.2))

	if _beat_voice_done:
		_beat_post_pause += dt
		if _beat_post_pause >= post_hold:
			_advance_to_beat(_beat_index + 1)
	elif _muted or DisplayServer.get_name().to_lower().contains("headless") or not _voice_player.playing:
		if _beat_elapsed >= fallback_dur + post_hold:
			_advance_to_beat(_beat_index + 1)


func _advance_to_beat(next_idx: int) -> void:
	if next_idx >= STORY_BEATS.size():
		_finish_playback()
		return

	_beat_index = next_idx
	_beat_elapsed = 0.0
	_beat_voice_done = false
	_beat_post_pause = 0.0

	var beat: Dictionary = STORY_BEATS[_beat_index]
	_act_label.text = str(beat["act_title"])
	_progress_label.text = "TRANSMISSION %d / %d" % [_beat_index + 1, STORY_BEATS.size()]
	_cam_caption_label.text = str(beat["cam_label"])

	var fac: String = str(beat["faction"])
	var col: Color = _faction_color(fac)
	_active_speaker_label.text = "● LIVE  ·  %s" % str(beat["speaker"])
	_active_speaker_label.add_theme_color_override("font_color", col)
	_active_line_label.text = "\"%s\"" % str(beat["text"])
	if _active_box != null:
		_active_box.add_theme_stylebox_override("panel", _make_style(Color(0.036, 0.022, 0.030, 0.96), col, 5, 8))

	_append_transcript_entry(str(beat["speaker"]), str(beat["text"]), col)
	_switch_3d_stage(str(beat["cam_stage"]))
	_update_beat_video(str(beat.get("video_path", "")))
	_play_beat_sfx(str(beat.get("sfx", "none")))
	_play_beat_voice(str(beat["voice_id"]))


func _faction_color(fac: String) -> Color:
	match fac:
		"VHN": return COLOR_VHN
		"BROTHERHOOD": return COLOR_BROTHERHOOD
		"TDF": return COLOR_TDF
		"CSDF": return COLOR_CSDF
		_: return COLOR_RANS


func _update_beat_video(video_path: String) -> void:
	if _video_player == null:
		return
	_video_player.stop()
	_video_player.visible = false
	if _video_clip != null:
		_video_clip.visible = false
	if video_path.is_empty() or DisplayServer.get_name().to_lower().contains("headless"):
		return
	var stream: VideoStream = null
	if ResourceLoader.exists(video_path):
		stream = ResourceLoader.load(video_path) as VideoStream
	if stream != null:
		_video_player.stream = stream
		if _video_clip != null:
			_video_clip.visible = true
		_video_player.visible = true
		_video_player.paused = _paused
		_video_player.play()


func _append_transcript_entry(speaker: String, line_text: String, col: Color) -> void:
	var row: Label = _make_label("[%s]: %s" % [speaker, line_text], 10, Color(col.r * 0.85 + 0.15, col.g * 0.85 + 0.15, col.b * 0.85 + 0.15, 0.88), true)
	_transcript_box.add_child(row)
	call_deferred("_scroll_transcript_bottom")


func _scroll_transcript_bottom() -> void:
	if is_instance_valid(_transcript_scroll):
		_transcript_scroll.scroll_vertical = int(_transcript_scroll.get_v_scroll_bar().max_value)


func _play_beat_sfx(sfx_kind: String) -> void:
	if _muted or _audio == null or DisplayServer.get_name().to_lower().contains("headless"):
		return
	match sfx_kind:
		"klaxon":
			_audio.play_klaxon()
		"battle_stations":
			_audio.play_battle_stations()
		"comms":
			_audio.play_comms_reply()
		"impact":
			_audio.play_hull_impact(true)


func _play_beat_voice(voice_id: String) -> void:
	if _muted or DisplayServer.get_name().to_lower().contains("headless") or _voice_player == null:
		return
	_voice_player.stop()
	var res_path: String = "res://assets/audio/voices/%s.mp3" % voice_id
	var stream: AudioStream = null
	if ResourceLoader.exists(res_path):
		stream = ResourceLoader.load(res_path) as AudioStream
	else:
		var abs_path: String = ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var raw: PackedByteArray = FileAccess.get_file_as_bytes(abs_path)
			if not raw.is_empty():
				var mp3: AudioStreamMP3 = AudioStreamMP3.new()
				mp3.data = raw
				stream = mp3
	if stream != null:
		_voice_player.stream = stream
		var has_video: bool = _video_player != null and _video_player.visible
		_voice_player.pitch_scale = 1.0 if (has_video or _speed <= 1.1) else 1.25
		_voice_player.play()


func _on_voice_finished() -> void:
	if not _paused and not _finished:
		_beat_voice_done = true
		_beat_post_pause = 0.0


func _finish_playback() -> void:
	_finished = true
	_progress_label.text = "PLAYBACK COMPLETE"
	_continue_btn.text = "RETURN TO SECTOR MAP →"
	_continue_btn.add_theme_stylebox_override("normal", _make_style(Color(0.08, 0.24, 0.30), COLOR_RANS, 5, 8))
	var camp: Node = get_node_or_null("/root/CampaignState") if is_inside_tree() else null
	if camp != null and camp.has_method("mark_cinder_event_seen"):
		camp.mark_cinder_event_seen()


func _toggle_pause() -> void:
	_paused = not _paused
	_pause_btn.text = "RESUME" if _paused else "PAUSE"
	if _voice_player != null:
		_voice_player.stream_paused = _paused
	if _video_player != null and _video_player.visible:
		_video_player.paused = _paused


func _toggle_speed() -> void:
	_speed = 2.0 if _speed < 1.5 else 1.0
	_speed_btn.text = "%.0fx" % _speed
	if _voice_player != null:
		var has_video: bool = _video_player != null and _video_player.visible
		_voice_player.pitch_scale = 1.0 if (has_video or _speed <= 1.1) else 1.25


func _skip_current_beat() -> void:
	if _finished:
		return
	if _voice_player != null:
		_voice_player.stop()
	_advance_to_beat(_beat_index + 1)


func _toggle_mute() -> void:
	_muted = not _muted
	_mute_btn.text = "SFX: MUTE" if _muted else "SFX: ON"
	if _audio != null and _audio.has_method("set_muted"):
		_audio.set_muted(_muted)
	if _muted and _voice_player != null:
		_voice_player.stop()


func _complete_and_exit() -> void:
	if _voice_player != null:
		_voice_player.stop()
	if _video_player != null:
		_video_player.stop()
	var camp: Node = get_node_or_null("/root/CampaignState") if is_inside_tree() else null
	if camp != null and camp.has_method("mark_cinder_event_seen"):
		camp.mark_cinder_event_seen()
	event_finished.emit()
	if _standalone_mode:
		get_tree().change_scene_to_file("res://scenes/sector_map.tscn")


# ---------------------------------------------------------------------------
# UI Helpers
# ---------------------------------------------------------------------------
func _make_style(bg: Color, border: Color, radius: int, pad: int) -> StyleBoxFlat:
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
	b.add_theme_stylebox_override("normal", _make_style(Color(accent.r * 0.14, accent.g * 0.14, accent.b * 0.14, 0.92), accent, 5, 7))
	b.add_theme_stylebox_override("hover", _make_style(Color(accent.r * 0.26, accent.g * 0.26, accent.b * 0.26, 0.96), accent, 5, 7))
	return b
