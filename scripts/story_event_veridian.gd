extends Control

# Act II Opening Story Event: "The Fall of the Armistice Line" (Veridian System)
# Triggered automatically upon completing Mission 02A (Operation Starfall) and replayable from the Sector Map.
# Combines an animated Veridian System Tactical Holotank, a high-impact 3D Optical Recon Feed (SubViewport)
# with articulated PDS turret storms, multistage Scythe missile separation, turbulent fireballs/shockwaves,
# sidewall shield flares, and circling LHA assault-lander deployment, synced to 14 voiced radio transmissions.

signal event_finished

const ShipMeshBuilder = preload("res://scripts/ship_mesh_builder.gd")
const BridgeAudioScript = preload("res://scripts/bridge_audio.gd")

const COLOR_BG: Color = Color(0.016, 0.028, 0.048, 1.0)
const COLOR_PANEL: Color = Color(0.032, 0.056, 0.092, 0.96)
const COLOR_EDGE: Color = Color(0.16, 0.34, 0.50, 0.90)
const COLOR_TEXT: Color = Color(0.88, 0.94, 0.99)
const COLOR_MUTED: Color = Color(0.54, 0.68, 0.80)
const COLOR_RANS: Color = Color(0.28, 0.86, 1.0)
const COLOR_VHN: Color = Color(0.98, 0.30, 0.28)
const COLOR_VSDF: Color = Color(0.42, 0.92, 0.66)
const COLOR_AMBER: Color = Color(1.0, 0.78, 0.30)

const SPACE_SKY_SHADER: String = """
shader_type sky;
uniform vec3 sun_dir = vec3(0.55, 0.38, 0.72);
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
	vec3 col = vec3(0.004, 0.009, 0.020);
	float band = exp(-abs(d.y * 0.82 + d.z * 0.48) * 4.0);
	float neb = noise3(d * 3.2 + vec3(1.1, -0.7, 2.3));
	col += vec3(0.03, 0.08, 0.18) * band * (0.4 + 0.8 * neb);
	col += vec3(0.08, 0.03, 0.12) * band * smoothstep(0.55, 0.88, noise3(d * 5.0 - vec3(2.0)));
	vec3 cell = floor(d * 250.0);
	float seed = hash3(cell);
	if (seed > 0.9960) {
		float b = (seed - 0.9960) / 0.0040;
		col += vec3(0.85, 0.92, 1.0) * (0.4 + 1.0 * b);
	}
	float sd = max(0.0, dot(d, s));
	col += vec3(1.0, 0.94, 0.78) * pow(sd, 1000.0) * 3.6 + vec3(0.95, 0.80, 0.50) * pow(sd, 40.0) * 0.42;
	COLOR = col;
}
"""

const LINDEN_PLANET_SHADER: String = """
shader_type spatial;
render_mode cull_back;
uniform vec3 sun_dir = vec3(0.55, 0.38, 0.72);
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
		p = p * 2.04 + vec3(3.7, 1.9, 5.1);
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
	float cont = fbm(n * 3.4 + vec3(1.2, -0.5, 2.3));
	float clouds = smoothstep(0.52, 0.78, fbm(n * 5.2 + vec3(TIME * 0.012, 0.0, -TIME * 0.008)));
	vec3 ocean = vec3(0.05, 0.22, 0.46);
	vec3 meadow = vec3(0.14, 0.46, 0.24);
	vec3 highland = vec3(0.32, 0.50, 0.28);
	float land_mask = smoothstep(0.47, 0.53, cont);
	vec3 surf = mix(ocean, mix(meadow, highland, smoothstep(0.55, 0.76, cont)), land_mask);
	surf = mix(surf, vec3(0.94, 0.97, 1.0), clouds * 0.74);
	float ndl = max(0.0, dot(normalize(NORMAL), normalize((VIEW_MATRIX * vec4(sun_dir, 0.0)).xyz)));
	float fres = pow(1.0 - max(0.0, dot(normalize(NORMAL), VIEW)), 3.0);
	ALBEDO = surf;
	ROUGHNESS = mix(0.24, 0.85, land_mask + clouds * 0.5);
	EMISSION = vec3(0.20, 0.60, 0.92) * fres * (0.25 + 0.75 * ndl) * 1.15;
}
"""

const FIREBALL_SHADER: String = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;
uniform vec4 core_color : source_color = vec4(1.0, 0.96, 0.82, 1.0);
uniform vec4 mid_color : source_color = vec4(1.0, 0.44, 0.10, 1.0);
uniform vec4 edge_color : source_color = vec4(0.28, 0.06, 0.03, 1.0);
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
uniform vec4 ring_color : source_color = vec4(1.0, 0.78, 0.42, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	float fade = pow(clamp(1.0 - progress, 0.0, 1.0), 1.5);
	float fresnel = 0.45 + 0.55 * (1.0 - abs(dot(NORMAL, VIEW)));
	ALBEDO = ring_color.rgb * (3.0 * fade);
	ALPHA = clamp(fade * fresnel * 0.95, 0.0, 1.0);
}
"""

# 14 synchronized narrative beats matching assets/audio/voices/veridian_01..14.mp3
# Key 3D combat/multistage/LHA beats include longer post_hold windows so the 3D battle plays out dramatically.
const STORY_BEATS: Array[Dictionary] = [
	{
		"voice_id": "veridian_01",
		"act": 1,
		"act_title": "ACT I — VERIDIAN ARMISTICE LINE PICKET",
		"cam_stage": "PICKET",
		"cam_label": "OPTICAL DRONE 01 // ODP IRONWATCH & TF-ALPHA PATROL",
		"speaker": "ODP IRONWATCH CONTROL",
		"faction": "VSDF",
		"text": "Veridian Control to Task Force Alpha and Task Force Beta. Armistice Line sensors clear. Oakhaven jump vector quiet. Maintain standard picket rotation.",
		"fallback_dur": 11.7,
		"post_hold": 1.0,
		"sfx": "comms"
	},
	{
		"voice_id": "veridian_02",
		"act": 2,
		"act_title": "ACT II — MID-SYSTEM PINCER TRANSLATION",
		"cam_stage": "HYPER_IN",
		"cam_label": "OPTICAL RECON 04 // NORTHERN & SOUTHERN HYPER-SPIKES",
		"speaker": "TF-ALPHA SENSORS (IRONWATCH)",
		"faction": "RANS",
		"text": "Wait—gravitic shear! Multiple massive hyper-translations in the northern and southern mid-system! They bypassed the jump gates completely!",
		"fallback_dur": 8.2,
		"post_hold": 1.2,
		"sfx": "klaxon"
	},
	{
		"voice_id": "veridian_03",
		"act": 2,
		"act_title": "ACT II — MID-SYSTEM PINCER TRANSLATION",
		"cam_stage": "HYPER_IN",
		"cam_label": "OPTICAL RECON 04 // VHN INVASION FLEETS & TRAILING HULLS",
		"speaker": "TF-BETA COMMANDER (NEW GENEVA)",
		"faction": "RANS",
		"text": "Reading two Vaelor Hegemony battle fleets: 2 battleships, 4 battlecruisers, 4 light cruisers, 12 destroyers each—plus 8 unidentified heavy hulls trailing behind. Possibly supply ships.",
		"fallback_dur": 14.0,
		"post_hold": 1.0,
		"sfx": "none"
	},
	{
		"voice_id": "veridian_04",
		"act": 2,
		"act_title": "ACT II — MID-SYSTEM PINCER TRANSLATION",
		"cam_stage": "HYPER_IN",
		"cam_label": "OPTICAL RECON 02 // VHN PINCER VECTORS ON IRONWATCH & LINDEN",
		"speaker": "ODP IRONWATCH CONTROL",
		"faction": "VSDF",
		"text": "Southern Hegemony force is vectoring straight on Ironwatch and Task Force Alpha! Northern force is burning directly for Linden! All batteries, General Quarters!",
		"fallback_dur": 8.7,
		"post_hold": 1.2,
		"sfx": "battle_stations"
	},
	{
		"voice_id": "veridian_05",
		"act": 2,
		"act_title": "ACT II — INTERCEPT & COURIER BREAKOUT",
		"cam_stage": "PICKET",
		"cam_label": "OPTICAL DRONE 07 // TF-BETA INTERCEPT & COURIER DETACHMENT",
		"speaker": "TF-BETA COMMANDER (NEW GENEVA)",
		"faction": "RANS",
		"text": "Task Force Alpha, hold the station as long as you can. We are plotting an intercept against their northern pincer to inflict maximum damage. Destroyer Vanguard—break formation, max burn for the New Geneva gate. Get word to Alcyone!",
		"fallback_dur": 12.8,
		"post_hold": 0.9,
		"sfx": "comms"
	},
	{
		"voice_id": "veridian_06",
		"act": 2,
		"act_title": "ACT II — INTERCEPT & COURIER BREAKOUT",
		"cam_stage": "PICKET",
		"cam_label": "OPTICAL DRONE 09 // RANS VANGUARD BURNING FOR NEW GENEVA GATE",
		"speaker": "RANS VANGUARD (COURIER DD)",
		"faction": "RANS",
		"text": "Copy, Task Force Beta! Burning hard for the New Geneva jump gate. Black-box recorder active. Godspeed, Admiral!",
		"fallback_dur": 7.7,
		"post_hold": 1.0,
		"sfx": "none"
	},
	{
		"voice_id": "veridian_07",
		"act": 3,
		"act_title": "ACT III — STANDOFF MISSILE SHOCK",
		"cam_stage": "SCYTHE_LAUNCH",
		"cam_label": "OPTICAL RECON 06 // VHN MASSIVE LONG-RANGE SCYTHE SALVO",
		"speaker": "TF-ALPHA SENSORS (IRONWATCH)",
		"faction": "RANS",
		"text": "Vampires! Vampires! Massive missile waves from the southern Hegemony fleet! Wait—that's impossible! They're far outside our maximum missile range!",
		"fallback_dur": 8.9,
		"post_hold": 2.4,
		"sfx": "klaxon"
	},
	{
		"voice_id": "veridian_08",
		"act": 3,
		"act_title": "ACT III — MULTISTAGE SCYTHE SEPARATION",
		"cam_stage": "STAGE2_IGNITE",
		"cam_label": "TRACKING CAM // MULTISTAGE SCYTHE BOOSTER SEPARATION & STAGE-2 IGNITION",
		"speaker": "TF-BETA SENSORS (NEW GENEVA)",
		"faction": "RANS",
		"text": "Second-stage ignition confirmed! The northern fleet just opened fire before we even closed to range—those aren't Iron Pikes! Counter-missile batteries, engage at will!",
		"fallback_dur": 9.5,
		"post_hold": 3.0,
		"sfx": "klaxon"
	},
	{
		"voice_id": "veridian_09",
		"act": 4,
		"act_title": "ACT IV — DESPERATE PDS DEFENSE: IRONWATCH FRONT",
		"cam_stage": "DEFENSE_ALPHA",
		"cam_label": "CLOSE ZOOM // TF-ALPHA & ODP IRONWATCH — ALL PDS BATTERIES FIRING",
		"speaker": "TF-ALPHA COMMANDER (IRONWATCH)",
		"faction": "RANS",
		"text": "We're being torn apart—we can't even reach them to return fire! Only the battlecruiser and three destroyers left, and Ironwatch's missile batteries are crippled! Surviving ships—execute emergency Hyper Out! Save the crews!",
		"fallback_dur": 15.9,
		"post_hold": 3.2,
		"sfx": "impact"
	},
	{
		"voice_id": "veridian_10",
		"act": 4,
		"act_title": "ACT IV — DESPERATE PDS DEFENSE: NEW GENEVA INTERCEPT",
		"cam_stage": "DEFENSE_BETA",
		"cam_label": "CLOSE ZOOM // TF-BETA UNDER SATURATION — EMERGENCY HYPER-OUT",
		"speaker": "TF-BETA COMMANDER (NEW GENEVA)",
		"faction": "RANS",
		"text": "We've lost the battlecruiser, two light cruisers, and four destroyers before even reaching firing range! Remaining units, break off and Hyper Out now! Avoid further senseless losses!",
		"fallback_dur": 13.0,
		"post_hold": 2.8,
		"sfx": "impact"
	},
	{
		"voice_id": "veridian_11",
		"act": 4,
		"act_title": "ACT IV — COURIER ESCAPE",
		"cam_stage": "DEFENSE_BETA",
		"cam_label": "OPTICAL DRONE 09 // SURVIVORS HYPERING OUT & COURIER ESCAPE",
		"speaker": "RANS VANGUARD (COURIER DD)",
		"faction": "RANS",
		"text": "New Geneva jump gate ahead! Telemetry black-box locked—translating now! Alcyone will know what happened here!",
		"fallback_dur": 7.9,
		"post_hold": 1.6,
		"sfx": "comms"
	},
	{
		"voice_id": "veridian_12",
		"act": 5,
		"act_title": "ACT V — THE HEGEMONY ULTIMATUM",
		"cam_stage": "ORBITAL_ULTIMATUM",
		"cam_label": "INTERCEPTED BROADCAST // HIGH ADMIRAL VIKTOR KAELEN (VHN 1ST FLEET)",
		"video_path": "res://assets/video/veridian_ultimatum.ogv",
		"speaker": "HIGH ADMIRAL VIKTOR KAELEN (VHN 1ST FLEET)",
		"faction": "VHN",
		"text": "People of Veridian. Your Alcyone protectors have fled and your orbital defense station is silenced. Broadcast unconditional surrender now, or we will destroy all orbital installations and commence orbital bombardment of military targets on Linden.",
		"fallback_dur": 15.1,
		"post_hold": 1.4,
		"sfx": "comms"
	},
	{
		"voice_id": "veridian_13",
		"act": 5,
		"act_title": "ACT V — CAPITULATION OF VERIDIAN",
		"cam_stage": "ORBITAL_ULTIMATUM",
		"cam_label": "ORBITAL FEED // PORT VALEN SURRENDER TRANSMISSION",
		"speaker": "VERIDIAN DEFENSE COUNCIL (PORT VALEN)",
		"faction": "VSDF",
		"text": "This is Port Valen... we have no options left. To spare Linden from orbital bombardment... Veridian surrenders. Standing down all remaining forces.",
		"fallback_dur": 17.4,
		"post_hold": 1.6,
		"sfx": "none"
	},
	{
		"voice_id": "veridian_14",
		"act": 6,
		"act_title": "ACT VI — LHA ASSAULT OCCUPATION",
		"cam_stage": "LHA_OCCUPATION",
		"cam_label": "ORBITAL CAM // CIRCLING VHN DOMINION LHAs DEPLOYING LANDERS",
		"speaker": "CMDR. CLARA THORNE (RNI ANALYSIS)",
		"faction": "RANS",
		"text": "Those eight trailing signatures weren't supply ships. They are Vaelor Dominion-class assault carriers—launching landing shuttles to occupy Linden and the Oakhaven orbital defense station. The Armistice Line has fallen.",
		"fallback_dur": 15.6,
		"post_hold": 4.2,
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
var _holotank: VeridianHolotankCanvas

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
# Veridian System Tactical Holotank Canvas
# ---------------------------------------------------------------------------
class VeridianHolotankCanvas extends Control:
	var beat_index: int = 0
	var beat_elapsed: float = 0.0
	var total_time: float = 0.0
	var act: int = 1

	const POS_LINDEN: Vector2 = Vector2(0.36, 0.50)
	const POS_IRONWATCH: Vector2 = Vector2(0.68, 0.56)
	const POS_GATE_GENEVA: Vector2 = Vector2(0.11, 0.48)
	const POS_GATE_OAKHAVEN: Vector2 = Vector2(0.89, 0.52)

	func _process(_delta: float) -> void:
		queue_redraw()

	func _pt(norm: Vector2) -> Vector2:
		var pad: Vector2 = Vector2(36.0, 42.0)
		var usable: Vector2 = Vector2(maxf(120.0, size.x - pad.x * 2.0), maxf(120.0, size.y - pad.y * 2.0))
		return pad + Vector2(norm.x * usable.x, norm.y * usable.y)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.024, 0.044, 1.0), true)

		var center: Vector2 = _pt(Vector2(0.50, 0.50))
		var rx: float = minf(size.x, size.y) * 0.43

		for frac in [0.33, 0.66, 1.0]:
			draw_arc(center, rx * frac, 0.0, TAU, 72, Color(0.14, 0.34, 0.48, 0.22 if frac < 1.0 else 0.42), 1.2)
		draw_line(Vector2(center.x - rx, center.y), Vector2(center.x + rx, center.y), Color(0.14, 0.32, 0.46, 0.16), 1.0)
		draw_line(Vector2(center.x, center.y - rx), Vector2(center.x, center.y + rx), Color(0.14, 0.32, 0.46, 0.16), 1.0)

		var sweep_ang: float = fmod(total_time * 0.55, TAU)
		draw_line(center, center + Vector2(cos(sweep_ang), sin(sweep_ang)) * rx, Color(0.26, 0.78, 0.96, 0.18), 1.6)

		var font: Font = ThemeDB.fallback_font
		draw_string(font, Vector2(18.0, 22.0), "VERIDIAN SYSTEM  ·  HYPER-LIMIT 12.2 LM (G4V)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.45, 0.74, 0.90, 0.85))
		draw_string(font, Vector2(size.x - 196.0, 22.0), "PLAYBACK T+%02d:%02d" % [int(total_time) / 60, int(total_time) % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.95, 0.78, 0.35, 0.90))

		var p_geneva: Vector2 = _pt(POS_GATE_GENEVA)
		var p_oakhaven: Vector2 = _pt(POS_GATE_OAKHAVEN)
		_draw_gate(p_geneva, "NEW GENEVA GATE", Color(0.32, 0.86, 1.0))
		_draw_gate(p_oakhaven, "OAKHAVEN GATE" + (" [BYPASSED]" if beat_index >= 1 else ""), Color(0.98, 0.40, 0.32) if beat_index >= 1 else Color(0.75, 0.62, 0.35))

		var p_linden: Vector2 = _pt(POS_LINDEN)
		var linden_col: Color = Color(0.96, 0.34, 0.30) if beat_index >= 13 else Color(0.30, 0.82, 0.62)
		draw_circle(p_linden, 19.0, Color(linden_col.r * 0.22, linden_col.g * 0.22, linden_col.b * 0.22, 0.9))
		draw_circle(p_linden, 12.5, linden_col)
		draw_arc(p_linden, 22.0, 0.0, TAU, 40, Color(linden_col.r, linden_col.g, linden_col.b, 0.55), 1.4)
		var linden_status: String = "VERIDIAN II (LINDEN)"
		if beat_index >= 13:
			linden_status += "  [VHN OCCUPIED]"
		elif beat_index >= 12:
			linden_status += "  [SURRENDERED]"
		draw_string(font, p_linden + Vector2(-58.0, 36.0), linden_status, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, linden_col)

		var p_iron: Vector2 = _pt(POS_IRONWATCH)
		var iron_crippled: bool = beat_index >= 8
		var iron_occupied: bool = beat_index >= 13
		var iron_col: Color = Color(0.96, 0.32, 0.30) if iron_occupied else (Color(1.0, 0.68, 0.22) if iron_crippled else Color(0.42, 0.92, 0.68))
		_draw_diamond(p_iron, 11.0, iron_col)
		draw_arc(p_iron, 16.0, 0.0, TAU, 28, Color(iron_col.r, iron_col.g, iron_col.b, 0.45), 1.2)
		var iron_tag: String = "ODP IRONWATCH"
		if iron_occupied:
			iron_tag += " [VHN BOARDED]"
		elif iron_crippled:
			iron_tag += " [CRIPPLED · MSL OFFLINE]"
		draw_string(font, p_iron + Vector2(-46.0, 28.0), iron_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, iron_col)

		var tf_a_pos: Vector2 = _pt(Vector2(0.65, 0.50))
		var tf_b_start: Vector2 = _pt(Vector2(0.20, 0.45))
		var tf_b_pos: Vector2 = tf_b_start
		if beat_index >= 4:
			var move_t: float = clampf(float(beat_index - 4) * 0.22 + beat_elapsed * 0.012, 0.0, 0.92)
			tf_b_pos = tf_b_start.lerp(_pt(Vector2(0.40, 0.28)), move_t)

		if beat_index >= 4 and beat_index <= 10:
			var cour_t: float = clampf((float(beat_index - 4) + clampf(beat_elapsed / 10.0, 0.0, 1.0)) / 6.2, 0.0, 1.0)
			var cour_pos: Vector2 = tf_b_start.lerp(p_geneva, cour_t)
			draw_line(tf_b_start, cour_pos, Color(0.32, 0.88, 1.0, 0.35), 1.2)
			_draw_chevron(cour_pos, (p_geneva - tf_b_start).normalized(), 6.5, Color(0.48, 0.96, 1.0))
			draw_string(font, cour_pos + Vector2(-42.0, -12.0), "RANS VANGUARD (DD)" if cour_t < 0.96 else "VANGUARD → JUMPED!", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.55, 0.98, 1.0))

		var rans_max_r: float = rx * 0.25
		if beat_index >= 6 and beat_index <= 9:
			if beat_index <= 8:
				draw_arc(tf_a_pos, rans_max_r, 0.0, TAU, 48, Color(0.28, 0.86, 1.0, 0.35), 1.5)
				draw_string(font, tf_a_pos + Vector2(-48.0, -rans_max_r - 6.0), "RANS MAX MSL RANGE", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.28, 0.86, 1.0, 0.72))
			if beat_index <= 9:
				draw_arc(tf_b_pos, rans_max_r, 0.0, TAU, 48, Color(0.28, 0.86, 1.0, 0.35), 1.5)

		var tf_a_escaped: bool = beat_index >= 9
		var tf_b_escaped: bool = beat_index >= 10

		if not tf_a_escaped:
			var a_oob: String = "1 BC · 4 CL · 8 DD"
			if beat_index == 8:
				a_oob = "1 BC · 0 CL · 3 DD [HYPER-OUT]"
			elif beat_index == 7:
				a_oob = "1 BC · 2 CL · 5 DD [HEAVY LOSS]"
			_draw_fleet_cluster(tf_a_pos, Vector2(0.0, 1.0), Color(0.28, 0.86, 1.0), 6 if beat_index < 8 else 3)
			draw_string(font, tf_a_pos + Vector2(-58.0, -18.0), "RANS TF-ALPHA  [%s]" % a_oob, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.35, 0.90, 1.0))
		elif beat_index == 9:
			var pulse: float = clampf(1.0 - beat_elapsed * 0.45, 0.0, 1.0)
			if pulse > 0.0:
				draw_arc(tf_a_pos, 14.0 + (1.0 - pulse) * 34.0, 0.0, TAU, 32, Color(0.45, 0.95, 1.0, pulse), 2.4)
				draw_string(font, tf_a_pos + Vector2(-44.0, -12.0), "TF-ALPHA HYPER-OUT", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.45, 0.95, 1.0, pulse))

		if not tf_b_escaped:
			var b_oob: String = "1 BC · 4 CL · 8 DD"
			if beat_index == 9:
				b_oob = "0 BC · 2 CL · 4 DD [HYPER-OUT]"
			elif beat_index >= 7:
				b_oob = "1 BC · 3 CL · 6 DD [UNDER FIRE]"
			var b_dir: Vector2 = Vector2(0.7, -0.7).normalized() if beat_index >= 4 else Vector2(1.0, 0.0)
			_draw_fleet_cluster(tf_b_pos, b_dir, Color(0.28, 0.86, 1.0), 6 if beat_index < 9 else 3)
			draw_string(font, tf_b_pos + Vector2(-62.0, -18.0), "RANS TF-BETA  [%s]" % b_oob, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.35, 0.90, 1.0))
		elif beat_index == 10:
			var pulse_b: float = clampf(1.0 - beat_elapsed * 0.45, 0.0, 1.0)
			if pulse_b > 0.0:
				draw_arc(tf_b_pos, 14.0 + (1.0 - pulse_b) * 34.0, 0.0, TAU, 32, Color(0.45, 0.95, 1.0, pulse_b), 2.4)
				draw_string(font, tf_b_pos + Vector2(-44.0, -12.0), "TF-BETA HYPER-OUT", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.45, 0.95, 1.0, pulse_b))

		if beat_index >= 1:
			var vhn_n_start: Vector2 = _pt(Vector2(0.56, 0.14))
			var vhn_s_start: Vector2 = _pt(Vector2(0.54, 0.86))
			var vhn_n_end: Vector2 = p_linden + Vector2(36.0, -34.0)
			var vhn_s_end: Vector2 = p_iron + Vector2(-24.0, 38.0)

			var adv: float = 0.0
			if beat_index >= 3:
				adv = clampf(float(beat_index - 2) / 9.5 + beat_elapsed * 0.008, 0.0, 1.0)
			var vhn_n_pos: Vector2 = vhn_n_start.lerp(vhn_n_end, adv)
			var vhn_s_pos: Vector2 = vhn_s_start.lerp(vhn_s_end, adv)

			if beat_index == 1:
				var ring_r: float = 12.0 + fmod(beat_elapsed * 26.0, 42.0)
				draw_arc(vhn_n_pos, ring_r, 0.0, TAU, 36, Color(1.0, 0.28, 0.25, 0.72), 2.2)
				draw_arc(vhn_s_pos, ring_r, 0.0, TAU, 36, Color(1.0, 0.28, 0.25, 0.72), 2.2)

			if beat_index >= 3 and beat_index < 12:
				draw_line(vhn_n_pos, p_linden, Color(0.98, 0.28, 0.26, 0.30), 1.4)
				draw_line(vhn_s_pos, p_iron, Color(0.98, 0.28, 0.26, 0.30), 1.4)

			_draw_fleet_cluster(vhn_n_pos, (p_linden - vhn_n_pos).normalized(), Color(0.98, 0.30, 0.28), 9)
			_draw_fleet_cluster(vhn_s_pos, (p_iron - vhn_s_pos).normalized(), Color(0.98, 0.30, 0.28), 9)

			var lha_n_pos: Vector2 = vhn_n_pos + Vector2(44.0, -24.0)
			var lha_s_pos: Vector2 = vhn_s_pos + Vector2(-42.0, 24.0)
			var lha_col: Color = Color(1.0, 0.45, 0.22) if beat_index >= 13 else Color(1.0, 0.78, 0.28)
			_draw_lha_cluster(lha_n_pos, lha_col)
			_draw_lha_cluster(lha_s_pos, lha_col)

			var vhn_oob: String = "2 BB · 4 BC · 4 CL · 12 DD"
			draw_string(font, vhn_n_pos + Vector2(-70.0, -22.0), "VHN NORTH TF  [%s]" % vhn_oob, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.42, 0.38))
			draw_string(font, vhn_s_pos + Vector2(-70.0, 28.0), "VHN SOUTH TF  [%s]" % vhn_oob, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.42, 0.38))

			var trail_lbl: String = "8× VHN LHA ASSAULT CARRIERS" if beat_index >= 13 else "8× UNMATCHED (SUPPLY?)"
			draw_string(font, lha_n_pos + Vector2(14.0, -6.0), trail_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, lha_col)
			draw_string(font, lha_s_pos + Vector2(14.0, 12.0), trail_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, lha_col)

			if beat_index >= 6 and beat_index <= 9:
				if not tf_a_escaped:
					_draw_missile_waves(vhn_s_pos, tf_a_pos, total_time, true)
					_draw_missile_waves(vhn_s_pos, p_iron, total_time + 0.35, true)
					_draw_cm_bursts(tf_a_pos, vhn_s_pos, total_time)
				if not tf_b_escaped:
					_draw_missile_waves(vhn_n_pos, tf_b_pos, total_time + 0.18, true)
					_draw_cm_bursts(tf_b_pos, vhn_n_pos, total_time + 0.4)

			if beat_index >= 13:
				_draw_shuttle_stream(lha_n_pos, p_linden, total_time)
				_draw_shuttle_stream(lha_s_pos, p_iron, total_time + 0.25)

		if beat_index >= 13:
			var banner: Rect2 = Rect2(Vector2(20.0, size.y - 44.0), Vector2(size.x - 40.0, 30.0))
			draw_rect(banner, Color(0.32, 0.05, 0.05, 0.88), true)
			draw_rect(banner, Color(1.0, 0.32, 0.28, 0.92), false, 1.5)
			draw_string(font, Vector2(34.0, size.y - 24.0), "STRATEGIC ALERT: VERIDIAN CHARTER SHATTERED  ·  ARMISTICE LINE FALLEN  ·  MISSION 03 AUTHORIZED", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.82, 0.78))

	func _draw_gate(pos: Vector2, label: String, col: Color) -> void:
		var pts: PackedVector2Array = PackedVector2Array()
		for i in range(6):
			var a: float = float(i) * TAU / 6.0
			pts.append(pos + Vector2(cos(a), sin(a)) * 9.0)
		pts.append(pts[0])
		draw_polyline(pts, col, 1.8)
		draw_string(ThemeDB.fallback_font, pos + Vector2(-40.0, 22.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, col)

	func _draw_diamond(pos: Vector2, r: float, col: Color) -> void:
		var pts: PackedVector2Array = PackedVector2Array([
			pos + Vector2(0.0, -r),
			pos + Vector2(r, 0.0),
			pos + Vector2(0.0, r),
			pos + Vector2(-r, 0.0)
		])
		draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.35))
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
			var rad: float = 0.0 if i == 0 else (6.0 + sqrt(float(i)) * 5.2)
			_draw_chevron(center + Vector2(cos(ang), sin(ang)) * rad, dir, 6.2 if i == 0 else 4.2, col)

	func _draw_lha_cluster(center: Vector2, col: Color) -> void:
		for i in range(8):
			var row: int = i / 4
			var c: int = i % 4
			var p: Vector2 = center + Vector2(float(c) * 7.5 - 11.0, float(row) * 7.5 - 3.5)
			draw_rect(Rect2(p - Vector2(2.2, 2.2), Vector2(4.4, 4.4)), col, true)

	func _draw_missile_waves(from_p: Vector2, to_p: Vector2, t: float, show_stage2: bool) -> void:
		draw_line(from_p, to_p, Color(1.0, 0.24, 0.20, 0.22), 1.0)
		var dir: Vector2 = (to_p - from_p).normalized()
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		for w in range(4):
			var prog: float = fmod(t * 0.42 + float(w) * 0.25, 1.0)
			var base_p: Vector2 = from_p.lerp(to_p, prog)
			for s in range(-1, 2):
				var mp: Vector2 = base_p + perp * float(s) * (6.0 + prog * 5.0)
				draw_circle(mp, 2.8 if prog > 0.48 else 2.2, Color(1.0, 0.36, 0.20) if prog > 0.48 else Color(1.0, 0.56, 0.24))
				draw_line(mp, mp - dir * 10.0, Color(1.0, 0.30, 0.16, 0.72), 1.4)
			if show_stage2 and prog > 0.44 and prog < 0.54:
				draw_arc(base_p, 11.0, 0.0, TAU, 16, Color(1.0, 0.85, 0.30, 0.85), 1.8)

	func _draw_cm_bursts(from_p: Vector2, toward_p: Vector2, t: float) -> void:
		var dir: Vector2 = (toward_p - from_p).normalized()
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		for k in range(3):
			var p: float = fmod(t * 0.85 + float(k) * 0.33, 1.0)
			var mp: Vector2 = from_p + dir * (10.0 + p * 44.0) + perp * float(k - 1) * 9.0
			draw_circle(mp, 2.2, Color(0.40, 0.96, 1.0))
			if p > 0.78:
				draw_arc(mp, (p - 0.78) * 32.0, 0.0, TAU, 14, Color(1.0, 0.88, 0.45, 0.80), 1.4)

	func _draw_shuttle_stream(from_p: Vector2, to_p: Vector2, t: float) -> void:
		draw_line(from_p, to_p, Color(1.0, 0.68, 0.24, 0.26), 1.2)
		var dir: Vector2 = (to_p - from_p).normalized()
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		for i in range(6):
			var p: float = fmod(t * 0.28 + float(i) * 0.166, 1.0)
			var sp: Vector2 = from_p.lerp(to_p, p) + perp * sin(float(i) * 2.1) * 5.0
			draw_circle(sp, 2.5, Color(1.0, 0.78, 0.30))


# ---------------------------------------------------------------------------
# Lifecycle & UI Construction
# ---------------------------------------------------------------------------
func set_standalone_mode(is_standalone: bool) -> void:
	_standalone_mode = is_standalone


func _ready() -> void:
	_vfx_rng.seed = 918273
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

	var kicker: Label = _make_label("RNI TACTICAL PLAYBACK  ·  STORY EVENT: THE FALL OF THE ARMISTICE LINE  ·  SOURCE: RANS VANGUARD BLACK-BOX", 10, COLOR_VHN)
	title_col.add_child(kicker)

	_act_label = _make_label("ACT I — VERIDIAN ARMISTICE LINE PICKET", 16, COLOR_TEXT)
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

	# --- MAIN SPLIT BODY (HOLOTANK LEFT | EXPANDED 3D + RADIO RIGHT) ---
	var body_row: HBoxContainer = HBoxContainer.new()
	body_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_row.add_theme_constant_override("separation", 10)
	root_col.add_child(body_row)

	var tank_panel: PanelContainer = PanelContainer.new()
	tank_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tank_panel.size_flags_stretch_ratio = 1.12
	tank_panel.add_theme_stylebox_override("panel", _make_style(Color(0.015, 0.03, 0.052, 0.98), COLOR_EDGE, 6, 4))
	body_row.add_child(tank_panel)

	_holotank = VeridianHolotankCanvas.new()
	_holotank.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_holotank.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tank_panel.add_child(_holotank)

	var right_col: VBoxContainer = VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 1.15
	right_col.add_theme_constant_override("separation", 10)
	body_row.add_child(right_col)

	# Right Top: Large 3D Optical Recon SubViewport
	var cam_panel: PanelContainer = PanelContainer.new()
	cam_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cam_panel.size_flags_stretch_ratio = 1.72
	cam_panel.add_theme_stylebox_override("panel", _make_style(Color(0.01, 0.018, 0.032, 1.0), COLOR_EDGE, 6, 3))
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
	v_bg.color = Color(0.01, 0.018, 0.032, 1.0)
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
	_video_player.volume_db = -80.0 # Audio is routed through CIC_VOX _voice_player for crisp naval radio sync
	_video_player.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_video_player.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_video_aspect.add_child(_video_player)

	var cam_overlay: PanelContainer = PanelContainer.new()
	cam_overlay.position = Vector2(10.0, 8.0)
	cam_overlay.add_theme_stylebox_override("panel", _make_style(Color(0.015, 0.028, 0.048, 0.80), COLOR_EDGE, 4, 5))
	cam_stack.add_child(cam_overlay)
	_cam_caption_label = _make_label("OPTICAL DRONE 01 // VERIDIAN SYSTEM", 10, COLOR_RANS)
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

	comms_col.add_child(_make_label("INTERCEPTED RADIO & SUBSPACE TRANSMISSIONS", 10, COLOR_MUTED))

	_active_box = PanelContainer.new()
	_active_box.add_theme_stylebox_override("panel", _make_style(Color(0.022, 0.042, 0.072, 0.96), COLOR_RANS, 5, 8))
	comms_col.add_child(_active_box)

	var active_v: VBoxContainer = VBoxContainer.new()
	active_v.add_theme_constant_override("separation", 3)
	_active_box.add_child(active_v)

	_active_speaker_label = _make_label("", 11, COLOR_RANS)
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
# 3D Optical Recon Scene, VFX Shaders & Articulated PDS Turret Director
# ---------------------------------------------------------------------------
func _build_3d_world() -> void:
	_world_3d = Node3D.new()
	_viewport_3d.add_child(_world_3d)

	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky: Sky = Sky.new()
	var sky_mat: ShaderMaterial = ShaderMaterial.new()
	sky_mat.shader = Shader.new()
	sky_mat.shader.code = SPACE_SKY_SHADER
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.24, 0.34, 0.48)
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.88
	env.glow_bloom = 0.34

	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	_world_3d.add_child(we)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.95, 0.84)
	sun.light_energy = 2.6
	sun.rotation_degrees = Vector3(-24.0, 36.0, 0.0)
	_world_3d.add_child(sun)

	var rim: DirectionalLight3D = DirectionalLight3D.new()
	rim.light_color = Color(0.32, 0.65, 1.0)
	rim.light_energy = 0.85
	rim.rotation_degrees = Vector3(22.0, -142.0, 0.0)
	_world_3d.add_child(rim)

	_camera_3d = Camera3D.new()
	_camera_3d.fov = 44.0
	_camera_3d.far = 5000.0
	_world_3d.add_child(_camera_3d)

	_stage_root = Node3D.new()
	_world_3d.add_child(_stage_root)

	_fx_container = Node3D.new()
	_world_3d.add_child(_fx_container)


func _make_linden_planet(radius: float) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 48
	sm.rings = 28
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = LINDEN_PLANET_SHADER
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


func _spawn_speed_streak(origin: Vector3, vel: Vector3, col: Color, length: float = 7.5) -> void:
	if _fx_container == null:
		return
	var mi: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(length, 0.04, 0.04)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(col.r, col.g, col.b, 0.45)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.0
	box.material = mat
	mi.mesh = box
	mi.position = origin
	_fx_container.add_child(mi)
	_active_fx.append({
		"node": mi,
		"kind": "TRACER",
		"vel": vel,
		"age": 0.0,
		"lifetime": 0.42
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
		"PICKET":
			var linden: MeshInstance3D = _make_linden_planet(185.0)
			linden.position = Vector3(-165.0, -72.0, -360.0)
			_stage_root.add_child(linden)
			var iron: Dictionary = ShipMeshBuilder.build_ods_ironwatch()
			var iron_root: Node3D = iron["root"]
			iron_root.position = Vector3(-58.0, 8.0, -72.0)
			iron_root.scale = Vector3.ONE
			_stage_root.add_child(iron_root)
			var bc: Node3D = ShipMeshBuilder.build_republic_battlecruiser("BC-11")["root"]
			bc.position = Vector3(24.0, -4.0, 22.0)
			_stage_root.add_child(bc)
			var cl: Node3D = ShipMeshBuilder.build_republic_cruiser("CL-24")["root"]
			cl.position = Vector3(12.0, -10.0, 40.0)
			_stage_root.add_child(cl)
			var dd1: Node3D = ShipMeshBuilder.build_republic_destroyer("DD-81")["root"]
			dd1.position = Vector3(42.0, 4.0, 8.0)
			_stage_root.add_child(dd1)
			var dd2: Node3D = ShipMeshBuilder.build_republic_destroyer("DD-84")["root"]
			dd2.position = Vector3(6.0, 9.0, 30.0)
			_stage_root.add_child(dd2)
			_stage_actors["ships"] = [bc, cl, dd1, dd2]

		"HYPER_IN":
			var bb1: Node3D = ShipMeshBuilder.build_vaelor_battleship()["root"]
			bb1.position = Vector3(-14.0, 4.0, -14.0)
			_stage_root.add_child(bb1)
			var bb2: Node3D = ShipMeshBuilder.build_vaelor_battleship()["root"]
			bb2.position = Vector3(-30.0, -6.0, 16.0)
			_stage_root.add_child(bb2)
			var bc1: Node3D = ShipMeshBuilder.build_vaelor_battlecruiser()["root"]
			bc1.position = Vector3(6.0, -5.0, -28.0)
			_stage_root.add_child(bc1)
			var bc2: Node3D = ShipMeshBuilder.build_vaelor_battlecruiser()["root"]
			bc2.position = Vector3(4.0, 11.0, 10.0)
			_stage_root.add_child(bc2)
			var lha1: Node3D = ShipMeshBuilder.build_vaelor_lha()["root"]
			lha1.position = Vector3(-62.0, 12.0, 4.0)
			_stage_root.add_child(lha1)
			var lha2: Node3D = ShipMeshBuilder.build_vaelor_lha()["root"]
			lha2.position = Vector3(-74.0, -8.0, -20.0)
			_stage_root.add_child(lha2)
			_spawn_shockwave(Vector3(-12.0, 2.0, -10.0), 42.0, Color(1.0, 0.34, 0.24, 1.0), 1.6)
			_spawn_shockwave(Vector3(-28.0, -6.0, 14.0), 38.0, Color(1.0, 0.34, 0.24, 1.0), 1.8)
			_spawn_fireball(Vector3(-18.0, 0.0, 0.0), 20.0, 1.3, false)
			_cam_shake = 0.65
			_stage_actors["fleet"] = [bb1, bb2, bc1, bc2, lha1, lha2]

		"SCYTHE_LAUNCH":
			var bb1: Node3D = ShipMeshBuilder.build_vaelor_battleship()["root"]
			bb1.position = Vector3(-22.0, 2.0, 0.0)
			_stage_root.add_child(bb1)
			var bb2: Node3D = ShipMeshBuilder.build_vaelor_battleship()["root"]
			bb2.position = Vector3(-38.0, -12.0, -24.0)
			_stage_root.add_child(bb2)
			var bc: Node3D = ShipMeshBuilder.build_vaelor_battlecruiser()["root"]
			bc.position = Vector3(-30.0, 10.0, 22.0)
			_stage_root.add_child(bc)
			var missiles: Array = []
			for i in range(24):
				var m: Node3D = ShipMeshBuilder.build_3d_missile("VAELOR_SCYTHE")
				m.scale = Vector3.ONE * 1.55
				var start_x: float = -16.0 - float(i % 6) * 6.5
				var start_y: float = float((i % 5) - 2) * 3.2
				var start_z: float = float((i / 6) - 1.5) * 8.5
				m.position = Vector3(start_x, start_y, start_z)
				_stage_root.add_child(m)
				missiles.append({"node": m, "origin": Vector3(start_x, start_y, start_z), "speed": _vfx_rng.randf_range(26.0, 34.0)})
			_stage_actors["missiles"] = missiles

		"STAGE2_IGNITE":
			# Hero close-up on a flying multistage Scythe missile + wingman swarm:
			# Camera zooms tight onto the hero missile as Stage-1 detaches & tumbles away and Stage-2 ignites!
			var pairs: Array = []
			for i in range(10):
				var is_hero: bool = (i == 0)
				var base_y: float = 0.0 if is_hero else float((i % 4) - 1.5) * 4.2
				var base_z: float = 0.0 if is_hero else (float((i / 4) - 1.0) * 6.0 + (4.5 if (i % 2 == 0) else -4.5))
				var start_x: float = 0.0 if is_hero else (-6.0 - float(i) * 3.8)
				var s1: Node3D = ShipMeshBuilder.build_3d_missile("VAELOR_SCYTHE")
				s1.scale = Vector3.ONE * (2.65 if is_hero else 1.85)
				s1.position = Vector3(start_x, base_y, base_z)
				_stage_root.add_child(s1)

				var s2: Node3D = ShipMeshBuilder.build_3d_missile("VAELOR_SCYTHE_STAGE2")
				s2.scale = Vector3.ONE * (2.85 if is_hero else 2.0)
				s2.position = Vector3(start_x, base_y, base_z)
				s2.visible = false
				_stage_root.add_child(s2)

				pairs.append({
					"is_hero": is_hero,
					"s1": s1,
					"s2": s2,
					"sep_time": 2.6 if is_hero else (1.4 + float(i) * 0.48),
					"separated": false,
					"tumble": Vector3(_vfx_rng.randf_range(-4.0, 4.0), _vfx_rng.randf_range(-3.0, 3.0), _vfx_rng.randf_range(-5.0, 5.0)),
					"drift": Vector3(-16.0, _vfx_rng.randf_range(-2.8, 2.8), _vfx_rng.randf_range(-2.8, 2.8))
				})
			_stage_actors["pairs"] = pairs

		"DEFENSE_ALPHA":
			# Zoomed-in desperate PDS battle: TF-Alpha (BC + 2 CL + 2 DD) screening the colossal 105-unit ODP Ironwatch!
			var iron_d: Dictionary = ShipMeshBuilder.build_ods_ironwatch()
			var iron: Node3D = iron_d["root"]
			iron.position = Vector3(-68.0, 10.0, -56.0)
			iron.scale = Vector3.ONE
			_stage_root.add_child(iron)
			_register_pd_turrets(iron_d)

			var bc_d: Dictionary = ShipMeshBuilder.build_republic_battlecruiser("BC-11")
			var bc: Node3D = bc_d["root"]
			bc.position = Vector3(14.0, -2.0, 14.0)
			_stage_root.add_child(bc)
			_register_pd_turrets(bc_d)
			_attach_sidewall(bc, Vector3(0.0, 0.2, 6.4))

			var cl_d: Dictionary = ShipMeshBuilder.build_republic_cruiser("CL-24")
			var cl: Node3D = cl_d["root"]
			cl.position = Vector3(4.0, -9.0, 28.0)
			_stage_root.add_child(cl)
			_register_pd_turrets(cl_d)
			_attach_sidewall(cl, Vector3(0.0, 0.1, 4.8))

			var dd1_d: Dictionary = ShipMeshBuilder.build_republic_destroyer("DD-81")
			var dd1: Node3D = dd1_d["root"]
			dd1.position = Vector3(28.0, 6.0, 2.0)
			_stage_root.add_child(dd1)
			_register_pd_turrets(dd1_d)

			var dd2_d: Dictionary = ShipMeshBuilder.build_republic_destroyer("DD-84")
			var dd2: Node3D = dd2_d["root"]
			dd2.position = Vector3(24.0, -6.0, 22.0)
			_stage_root.add_child(dd2)
			_register_pd_turrets(dd2_d)

			var incoming: Array = []
			for i in range(18):
				var m: Node3D = ShipMeshBuilder.build_3d_missile("VAELOR_SCYTHE_STAGE2")
				m.scale = Vector3.ONE * 1.65
				m.rotation_degrees = Vector3(0.0, 180.0, 0.0)
				m.position = Vector3(68.0 + float(i) * 7.5, _vfx_rng.randf_range(-14.0, 14.0), _vfx_rng.randf_range(-24.0, 28.0))
				_stage_root.add_child(m)
				incoming.append(m)

			var cms: Array = []
			for j in range(10):
				var cm: Node3D = ShipMeshBuilder.build_3d_missile("COUNTER_MISSILE")
				cm.scale = Vector3.ONE * 1.45
				cm.position = Vector3(14.0 + float(j % 4) * 5.0, _vfx_rng.randf_range(-8.0, 8.0), _vfx_rng.randf_range(-8.0, 24.0))
				_stage_root.add_child(cm)
				cms.append(cm)

			_stage_actors["iron"] = iron
			_stage_actors["bc"] = bc
			_stage_actors["cl"] = cl
			_stage_actors["incoming"] = incoming
			_stage_actors["cms"] = cms

		"DEFENSE_BETA":
			# Zoomed-in TF-Beta desperate intercept: BC taking fatal hits, PDS blazing, survivors flashing into Hyper-Out!
			var bc_d: Dictionary = ShipMeshBuilder.build_republic_battlecruiser("BC-19")
			var bc: Node3D = bc_d["root"]
			bc.position = Vector3(-4.0, 1.0, 0.0)
			_stage_root.add_child(bc)
			_register_pd_turrets(bc_d)
			_attach_sidewall(bc, Vector3(0.0, 0.2, 6.4))

			var cl1_d: Dictionary = ShipMeshBuilder.build_republic_cruiser("CL-31")
			var cl1: Node3D = cl1_d["root"]
			cl1.position = Vector3(8.0, -7.0, 14.0)
			_stage_root.add_child(cl1)
			_register_pd_turrets(cl1_d)

			var cl2_d: Dictionary = ShipMeshBuilder.build_republic_cruiser("CL-33")
			var cl2: Node3D = cl2_d["root"]
			cl2.position = Vector3(-12.0, 8.0, -14.0)
			_stage_root.add_child(cl2)
			_register_pd_turrets(cl2_d)

			var dd1_d: Dictionary = ShipMeshBuilder.build_republic_destroyer("DD-92")
			var dd1: Node3D = dd1_d["root"]
			dd1.position = Vector3(14.0, 5.0, -8.0)
			_stage_root.add_child(dd1)
			_register_pd_turrets(dd1_d)

			var dd2_d: Dictionary = ShipMeshBuilder.build_republic_destroyer("DD-95")
			var dd2: Node3D = dd2_d["root"]
			dd2.position = Vector3(-16.0, -4.0, 12.0)
			_stage_root.add_child(dd2)
			_register_pd_turrets(dd2_d)

			var incoming: Array = []
			for i in range(18):
				var m: Node3D = ShipMeshBuilder.build_3d_missile("VAELOR_SCYTHE_STAGE2")
				m.scale = Vector3.ONE * 1.45
				m.rotation_degrees = Vector3(0.0, 180.0, 0.0)
				m.position = Vector3(46.0 + float(i) * 6.0, _vfx_rng.randf_range(-9.0, 9.0), _vfx_rng.randf_range(-14.0, 14.0))
				_stage_root.add_child(m)
				incoming.append(m)

			var cms: Array = []
			for j in range(10):
				var cm: Node3D = ShipMeshBuilder.build_3d_missile("COUNTER_MISSILE")
				cm.scale = Vector3.ONE * 1.35
				cm.position = Vector3(6.0 + float(j % 4) * 3.8, _vfx_rng.randf_range(-6.0, 6.0), _vfx_rng.randf_range(-10.0, 10.0))
				_stage_root.add_child(cm)
				cms.append(cm)

			_stage_actors["bc"] = bc
			_stage_actors["survivors"] = [cl1, cl2, dd1, dd2]
			_stage_actors["incoming"] = incoming
			_stage_actors["cms"] = cms
			_stage_actors["hyper_triggered"] = false

		"ORBITAL_ULTIMATUM":
			var linden: MeshInstance3D = _make_linden_planet(145.0)
			linden.position = Vector3(36.0, -82.0, -210.0)
			_stage_root.add_child(linden)
			var bb1: Node3D = ShipMeshBuilder.build_vaelor_battleship()["root"]
			bb1.position = Vector3(-14.0, 4.0, -8.0)
			bb1.rotation_degrees = Vector3(0.0, -18.0, 0.0)
			_stage_root.add_child(bb1)
			var bb2: Node3D = ShipMeshBuilder.build_vaelor_battleship()["root"]
			bb2.position = Vector3(22.0, -4.0, -36.0)
			bb2.rotation_degrees = Vector3(0.0, -22.0, 0.0)
			_stage_root.add_child(bb2)
			var bc1: Node3D = ShipMeshBuilder.build_vaelor_battlecruiser()["root"]
			bc1.position = Vector3(-30.0, -10.0, -46.0)
			_stage_root.add_child(bc1)

		"LHA_OCCUPATION":
			# 3 Dominion LHAs over sunlit Linden, camera orbiting smoothly around the lead LHA as landers deploy from bays!
			var linden: MeshInstance3D = _make_linden_planet(165.0)
			linden.position = Vector3(28.0, -148.0, -155.0)
			_stage_root.add_child(linden)

			var lha1: Node3D = ShipMeshBuilder.build_vaelor_lha()["root"]
			lha1.position = Vector3(0.0, 6.0, 0.0)
			_stage_root.add_child(lha1)
			var lha2: Node3D = ShipMeshBuilder.build_vaelor_lha()["root"]
			lha2.position = Vector3(-36.0, 14.0, -26.0)
			_stage_root.add_child(lha2)
			var lha3: Node3D = ShipMeshBuilder.build_vaelor_lha()["root"]
			lha3.position = Vector3(34.0, 11.0, -34.0)
			_stage_root.add_child(lha3)

			var landers: Array = []
			var bays: Array[Vector3] = [
				Vector3(-4.0, 2.5, 0.0), Vector3(2.0, 2.5, 2.0), Vector3(-2.0, 2.5, -2.5),
				Vector3(-36.0, 10.5, -26.0), Vector3(34.0, 7.5, -34.0)
			]
			for i in range(18):
				var ld: Node3D = ShipMeshBuilder.build_vaelor_assault_lander()["root"]
				ld.scale = Vector3.ONE * 0.78
				var bay: Vector3 = bays[i % bays.size()]
				var phase: float = float(i) / 18.0
				ld.position = bay + Vector3(phase * 14.0, -phase * 48.0, -phase * 42.0)
				ld.rotation_degrees = Vector3(-28.0, -24.0 + float(i % 3) * 8.0, 0.0)
				_stage_root.add_child(ld)
				landers.append({"node": ld, "bay": bay, "prog": phase, "spread": Vector3(float((i % 5) - 2) * 3.2, 0.0, float((i % 3) - 1) * 3.2)})
			_stage_actors["landers"] = landers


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
		"PICKET":
			var ang: float = 0.35 + t * 0.065
			_apply_camera_with_shake(
				Vector3(-12.0 + cos(ang) * 118.0, 26.0 + sin(t * 0.25) * 5.0, -18.0 + sin(ang) * 118.0),
				Vector3(-18.0, 2.0, -24.0),
				dt
			)
			for ship in _stage_actors.get("ships", []):
				(ship as Node3D).position.x += dt * 1.5

		"HYPER_IN":
			_apply_camera_with_shake(
				Vector3(38.0 - t * 0.9, 13.0, 44.0 - t * 0.7),
				Vector3(-18.0, 0.0, -6.0),
				dt
			)
			for ship in _stage_actors.get("fleet", []):
				(ship as Node3D).position.x += dt * 3.0

		"SCYTHE_LAUNCH":
			# Cut between capital ship broadside salvo launch & tracking the missile swarm
			if fmod(t, 9.0) < 5.0:
				_apply_camera_with_shake(
					Vector3(18.0 + sin(t * 0.35) * 4.0, 8.0, 32.0),
					Vector3(-10.0, 0.0, -4.0),
					dt
				)
			else:
				_apply_camera_with_shake(
					Vector3(34.0, 5.0, 18.0),
					Vector3(4.0, 0.0, 0.0),
					dt
				)
			for item in _stage_actors.get("missiles", []):
				var mn: Node3D = item["node"]
				mn.position.x += dt * float(item["speed"])
				if mn.position.x > 68.0:
					mn.position = item["origin"]
					_spawn_fireball(mn.position + Vector3(-1.5, 0.0, 0.0), 2.4, 0.35, false)

		"STAGE2_IGNITE":
			# Tight close-up zoom tracking the Hero Multistage Scythe missile as Stage-1 separates & Stage-2 ignites!
			var pairs: Array = _stage_actors.get("pairs", [])
			var hero_pos: Vector3 = Vector3.ZERO
			for pair in pairs:
				var is_hero: bool = bool(pair.get("is_hero", false))
				var s1: Node3D = pair["s1"]
				var s2: Node3D = pair["s2"]
				if not bool(pair["separated"]):
					s1.position.x += dt * (14.0 if is_hero else 16.0)
					s2.position = s1.position
					if t >= float(pair["sep_time"]):
						pair["separated"] = true
						s2.visible = true
						s2.position = s1.position + Vector3(1.8, 0.0, 0.0)
						_spawn_fireball(s1.position + Vector3(0.8, 0.0, 0.0), 3.4 if is_hero else 4.2, 0.65, false)
						_spawn_shockwave(s1.position + Vector3(0.8, 0.0, 0.0), 6.5 if is_hero else 7.5, Color(1.0, 0.55, 0.18, 1.0), 0.65)
						_cam_shake = maxf(_cam_shake, 0.65 if is_hero else 0.35)
				else:
					# Stage-1 booster tumbles away; Stage-2 darts forward at blazing speed!
					s1.position += (pair["drift"] as Vector3) * dt
					s1.rotation += (pair["tumble"] as Vector3) * dt
					s2.position.x += dt * (24.0 if is_hero else 40.0)
					if is_hero and t >= float(pair["sep_time"]) + 5.8:
						# Reset hero cycle cleanly so the player can watch another close-up separation if beat continues
						pair["separated"] = false
						pair["sep_time"] = t + 2.4
						s1.position = Vector3(s2.position.x, 0.0, 0.0)
						s1.rotation = Vector3.ZERO
						s2.position = s1.position
						s2.visible = false
					elif not is_hero and s2.position.x > hero_pos.x + 56.0:
						pair["separated"] = false
						pair["sep_time"] = t + _vfx_rng.randf_range(0.9, 2.4)
						s1.position = Vector3(hero_pos.x - 26.0, _vfx_rng.randf_range(-7.0, 7.0), _vfx_rng.randf_range(-9.0, 9.0))
						s1.rotation = Vector3.ZERO
						s2.position = s1.position
						s2.visible = false
				if is_hero:
					hero_pos = s2.position if bool(pair["separated"]) else s1.position

			# Smooth close-up orbit around the Hero Missile (tight 8.2-unit radius so the missile fills the frame!)
			var m_ang: float = 0.42 + sin(t * 0.48) * 0.62
			var m_rad: float = 8.2 + sin(t * 0.35) * 1.4
			_apply_camera_with_shake(
				hero_pos + Vector3(cos(m_ang) * m_rad, 2.2 + sin(t * 0.6) * 0.9, sin(m_ang) * m_rad),
				hero_pos + Vector3(0.6, 0.0, 0.0),
				dt
			)
			if _vfx_rng.randf() < 0.60:
				_spawn_speed_streak(
					hero_pos + Vector3(34.0, _vfx_rng.randf_range(-10.0, 10.0), _vfx_rng.randf_range(-12.0, 12.0)),
					Vector3(-135.0, 0.0, 0.0),
					Color(0.85, 0.94, 1.0),
					9.5
				)

		"DEFENSE_ALPHA", "DEFENSE_BETA":
			# Smooth 360-degree circling camera orbiting around the defending task force (pulled back in Alpha to frame colossal Ironwatch!)
			var is_alpha: bool = (_current_cam_stage == "DEFENSE_ALPHA")
			var focus_pt: Vector3 = Vector3(-16.0, 4.0, -14.0) if is_alpha else Vector3(-2.0, 0.5, 0.0)
			var orbit_ang: float = (0.38 if is_alpha else 0.55) + t * (0.24 if is_alpha else 0.36)
			var orbit_r: float = (84.0 if is_alpha else 31.0) + sin(t * 0.42) * (6.0 if is_alpha else 4.5)
			var cam_y: float = (22.0 if is_alpha else 8.5) + sin(t * 0.55) * (5.5 if is_alpha else 4.2)
			_apply_camera_with_shake(
				focus_pt + Vector3(cos(orbit_ang) * orbit_r, cam_y, sin(orbit_ang) * orbit_r),
				focus_pt,
				dt
			)

			var aim_pts: Array[Vector3] = []
			for m in _stage_actors.get("incoming", []):
				var mn: Node3D = m
				mn.position.x -= dt * 32.0
				aim_pts.append(mn.position)
				if mn.position.x < 10.0 and mn.position.x > -24.0 and _vfx_rng.randf() < dt * 2.4:
					# Intercepted or hull/sidewall impact!
					var is_sw_hit: bool = mn.position.x < 8.0 and _vfx_rng.randf() < 0.45
					_spawn_fireball(mn.position, _vfx_rng.randf_range(4.2, 8.5), 0.95, is_sw_hit)
					_spawn_shockwave(mn.position, _vfx_rng.randf_range(7.0, 14.0), Color(0.32, 0.90, 1.0, 1.0) if is_sw_hit else Color(1.0, 0.62, 0.24, 1.0), 0.72)
					if is_sw_hit:
						_pulse_sidewalls(1.9)
					_cam_shake = maxf(_cam_shake, 0.65)
					mn.position = Vector3(62.0 + _vfx_rng.randf_range(0.0, 28.0), _vfx_rng.randf_range(-10.0, 10.0), _vfx_rng.randf_range(-16.0, 16.0))
				elif mn.position.x < -28.0:
					mn.position = Vector3(64.0 + _vfx_rng.randf_range(0.0, 24.0), _vfx_rng.randf_range(-10.0, 10.0), _vfx_rng.randf_range(-16.0, 16.0))

			for cm in _stage_actors.get("cms", []):
				var cn: Node3D = cm
				cn.position.x += dt * 34.0
				if cn.position.x > 46.0:
					_spawn_fireball(cn.position, 3.6, 0.55, false)
					cn.position = Vector3(6.0, _vfx_rng.randf_range(-6.0, 6.0), _vfx_rng.randf_range(-10.0, 12.0))

			# Rapid desperate PDS railgun tracer curtains!
			_pd_burst_timer -= dt
			if _pd_burst_timer <= 0.0:
				_pd_burst_timer = 0.075
				_fire_pds_turrets(aim_pts, Color(0.45, 0.96, 1.0))

			# Periodic heavy capital-ship/station impacts
			_explosion_timer -= dt
			if _explosion_timer <= 0.0:
				_explosion_timer = _vfx_rng.randf_range(1.1, 2.0)
				var hit_center: Vector3 = (Vector3(-48.0, 10.0, -38.0) if _vfx_rng.randf() < 0.6 else Vector3(14.0, -2.0, 14.0)) if _current_cam_stage == "DEFENSE_ALPHA" else Vector3(-4.0, 1.0, 0.0)
				var spread_xy: float = 16.0 if (_current_cam_stage == "DEFENSE_ALPHA" and hit_center.x < 0.0) else 5.0
				hit_center += Vector3(_vfx_rng.randf_range(-spread_xy, spread_xy), _vfx_rng.randf_range(-spread_xy * 0.5, spread_xy * 0.5), _vfx_rng.randf_range(-spread_xy, spread_xy))
				var blast_r: float = _vfx_rng.randf_range(11.0, 17.0) if (_current_cam_stage == "DEFENSE_ALPHA" and hit_center.x < 0.0) else _vfx_rng.randf_range(7.5, 11.5)
				_spawn_fireball(hit_center, blast_r, 1.25, false)
				_spawn_shockwave(hit_center, blast_r * 1.9, Color(1.0, 0.52, 0.16, 1.0), 0.95)
				_cam_shake = maxf(_cam_shake, 0.95)

			# In DEFENSE_BETA, surviving ships flash into cyan-white Hyper-Out jump on Beat 11!
			if _current_cam_stage == "DEFENSE_BETA" and _beat_index >= 10 and not bool(_stage_actors.get("hyper_triggered", false)):
				_stage_actors["hyper_triggered"] = true
				for surv in _stage_actors.get("survivors", []):
					var sn: Node3D = surv
					_spawn_fireball(sn.position, 11.0, 1.1, true)
					_spawn_shockwave(sn.position, 22.0, Color(0.38, 0.94, 1.0, 1.0), 1.2)
					sn.visible = false

		"ORBITAL_ULTIMATUM":
			_apply_camera_with_shake(
				Vector3(-42.0 + t * 0.85, 12.0, 36.0),
				Vector3(8.0, -16.0, -48.0),
				dt
			)

		"LHA_OCCUPATION":
			# Smooth 360-degree circling orbit around the lead Dominion LHA as assault landers pour from its bays toward Linden!
			var orbit_ang: float = -0.75 + t * 0.34
			var orbit_r: float = 46.0 + sin(t * 0.3) * 5.0
			var cam_pos: Vector3 = Vector3(cos(orbit_ang) * orbit_r, 15.0 + sin(t * 0.45) * 4.5, sin(orbit_ang) * orbit_r)
			_apply_camera_with_shake(cam_pos, Vector3(0.0, 1.0, -4.0), dt)

			for item in _stage_actors.get("landers", []):
				var ln: Node3D = item["node"]
				item["prog"] = float(item["prog"]) + dt * 0.085
				if float(item["prog"]) >= 1.0:
					item["prog"] = 0.0
				var p: float = float(item["prog"])
				var bay: Vector3 = item["bay"]
				var spread: Vector3 = item["spread"]
				# Smooth curved drop out of the ventral bay, then diving down toward Linden
				ln.position = bay + Vector3(p * 18.0, -pow(p, 1.25) * 62.0, -p * 48.0) + spread * p


# ---------------------------------------------------------------------------
# Playback Sequencer & Voice Synchronization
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
			1: target_tension = 0.0
			2: target_tension = 0.58
			3: target_tension = 0.85
			4: target_tension = 1.0
			5: target_tension = 0.42
			6: target_tension = 0.68
		_audio.set_tension_level(target_tension, dt)

	if _active_box != null and cur_act >= 2 and cur_act <= 4:
		var pulse: float = 0.5 + 0.5 * sin(_total_time * (7.5 if cur_act == 4 else 4.5))
		var border_col: Color = COLOR_VHN.lerp(COLOR_AMBER, 0.35 * (1.0 - pulse))
		_active_box.add_theme_stylebox_override("panel", _make_style(Color(0.055 * pulse + 0.02, 0.022, 0.036, 0.96), border_col, 5, 8))

	_update_3d_stage(dt)

	if _beat_index < 0 or _beat_index >= STORY_BEATS.size():
		return
	var beat: Dictionary = STORY_BEATS[_beat_index]
	var fallback_dur: float = float(beat.get("fallback_dur", 10.0))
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
	var col: Color = COLOR_VHN if fac == "VHN" else (COLOR_VSDF if fac == "VSDF" else COLOR_RANS)
	_active_speaker_label.text = "● LIVE  ·  %s" % str(beat["speaker"])
	_active_speaker_label.add_theme_color_override("font_color", col)
	_active_line_label.text = "\"%s\"" % str(beat["text"])
	if _active_box != null:
		_active_box.add_theme_stylebox_override("panel", _make_style(Color(0.022, 0.042, 0.072, 0.96), col, 5, 8))

	_append_transcript_entry(str(beat["speaker"]), str(beat["text"]), col)
	_switch_3d_stage(str(beat["cam_stage"]))
	_update_beat_video(str(beat.get("video_path", "")))
	_play_beat_sfx(str(beat.get("sfx", "none")))
	_play_beat_voice(str(beat["voice_id"]))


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
	var row: Label = _make_label("[%s]: %s" % [speaker, line_text], 10, Color(col.r * 0.85 + 0.15, col.g * 0.85 + 0.15, col.b * 0.85 + 0.15, 0.85), true)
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
		# Lock 1.0x pitch during video transmissions so Kaelen's lip-sync stays frame-accurate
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
	_continue_btn.text = "PROCEED TO MISSION 03 →"
	_continue_btn.add_theme_stylebox_override("normal", _make_style(Color(0.08, 0.24, 0.30), COLOR_RANS, 5, 8))
	var camp: Node = get_node_or_null("/root/CampaignState") if is_inside_tree() else null
	if camp != null and camp.has_method("mark_veridian_event_seen"):
		camp.mark_veridian_event_seen()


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
	if camp != null and camp.has_method("mark_veridian_event_seen"):
		camp.mark_veridian_event_seen()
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
