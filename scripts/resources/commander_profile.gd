class_name CommanderProfile
extends Resource

const GENDER_DEFS: Dictionary = {
	"female": {
		"id": "female",
		"label": "FEMALE",
		"pronouns": "She / Her",
		"salutation": "Ma'am",
		"subject": "she",
		"object": "her",
		"possessive": "her"
	},
	"male": {
		"id": "male",
		"label": "MALE",
		"pronouns": "He / Him",
		"salutation": "Sir",
		"subject": "he",
		"object": "him",
		"possessive": "his"
	},
	"non_binary": {
		"id": "non_binary",
		"label": "NON-BINARY",
		"pronouns": "They / Them",
		"salutation": "Captain",
		"subject": "they",
		"object": "them",
		"possessive": "their"
	}
}

const COMMAND_STYLES: Dictionary = {
	"tactician": {
		"id": "tactician",
		"title": "THE TACTICIAN",
		"tagline": "Methodical · Sensor & EW Specialist",
		"perk_short": "+8% EW Track Quality",
		"bio_note": "Patient, analytical, and lethal at light-minute ranges. Reads enemy grav-wedges like sheet music.",
		"accent": Color(0.32, 0.88, 1.0),
		"ew_track_bonus": 0.08,
		"reload_speed_mult": 1.0,
		"energy_dps_mult": 1.0,
		"sidewall_hp_mult": 1.0,
		"pd_bonus": 0.0,
		"dc_speed_mult": 1.0,
		"starting_political_will": 0
	},
	"aggressor": {
		"id": "aggressor",
		"title": "THE DAREDEVIL",
		"tagline": "Audacious · High-Tempo Striker",
		"perk_short": "-15% Missile Reload · +10% Energy DPS",
		"bio_note": "Decisive under fire. Pushes Warspite's launchers and beam batteries to the red line to seize the initiative.",
		"accent": Color(1.0, 0.48, 0.32),
		"ew_track_bonus": 0.0,
		"reload_speed_mult": 0.85,
		"energy_dps_mult": 1.10,
		"sidewall_hp_mult": 1.0,
		"pd_bonus": 0.0,
		"dc_speed_mult": 1.0,
		"starting_political_will": 0
	},
	"guardian": {
		"id": "guardian",
		"title": "THE AEGIS",
		"tagline": "Steadfast · Defensive Bastion",
		"perk_short": "+12% Sidewall Capacity · +8% PD Intercept",
		"bio_note": "Unflappable in a missile storm. Keeps sidewalls angled, escorts tight, and brings every crewman home.",
		"accent": Color(0.34, 0.94, 0.68),
		"ew_track_bonus": 0.0,
		"reload_speed_mult": 1.0,
		"energy_dps_mult": 1.0,
		"sidewall_hp_mult": 1.12,
		"pd_bonus": 0.08,
		"dc_speed_mult": 1.0,
		"starting_political_will": 0
	},
	"diplomat": {
		"id": "diplomat",
		"title": "THE DIPLOMAT",
		"tagline": "Measured · Strategic Envoy-Captain",
		"perk_short": "+1 RANS Political Will · +20% Damage Control",
		"bio_note": "Cool-headed statesperson trusted by Highgate Command. Commands calm discipline on the bridge and across the sector.",
		"accent": Color(1.0, 0.82, 0.36),
		"ew_track_bonus": 0.0,
		"reload_speed_mult": 1.0,
		"energy_dps_mult": 1.0,
		"sidewall_hp_mult": 1.0,
		"pd_bonus": 0.0,
		"dc_speed_mult": 1.20,
		"starting_political_will": 1
	}
}

const PRESET_COMMANDERS: Array[Dictionary] = [
	{
		"id": "elena_vasquez",
		"commander_name": "Elena Vasquez",
		"gender": "female",
		"portrait_id": "cmdr_elena_vasquez",
		"portrait_ids": [
			"cmdr_elena_vasquez",
			"cmdr_elena_vasquez_alt1",
			"cmdr_elena_vasquez_alt2",
			"cmdr_elena_vasquez_alt3",
			"cmdr_elena_vasquez_alt4",
			"cmdr_elena_vasquez_alt5"
		],
		"command_style": "tactician",
		"bio": "Former Naval War College EW instructor at Solace III. Topped her class in light-delay salvo calculus before taking command of RANS Warspite."
	},
	{
		"id": "haruka_takahashi",
		"commander_name": "Haruka Takahashi",
		"gender": "female",
		"portrait_id": "cmdr_haruka_takahashi",
		"portrait_ids": [
			"cmdr_haruka_takahashi",
			"cmdr_haruka_takahashi_alt1",
			"cmdr_haruka_takahashi_alt2",
			"cmdr_haruka_takahashi_alt3",
			"cmdr_haruka_takahashi_alt4",
			"cmdr_haruka_takahashi_alt5"
		],
		"command_style": "guardian",
		"bio": "Veteran of the Vespera frontier patrols. Renowned across Home Fleet for holding formation under saturation fire and bringing battered escort divisions home without a single hull lost."
	},
	{
		"id": "astrid_lindqvist",
		"commander_name": "Astrid Lindqvist",
		"gender": "female",
		"portrait_id": "cmdr_astrid_lindqvist",
		"portrait_ids": [
			"cmdr_astrid_lindqvist",
			"cmdr_astrid_lindqvist_alt1",
			"cmdr_astrid_lindqvist_alt2",
			"cmdr_astrid_lindqvist_alt3",
			"cmdr_astrid_lindqvist_alt4",
			"cmdr_astrid_lindqvist_alt5"
		],
		"command_style": "aggressor",
		"bio": "Hard-charging destroyer flotilla commander promoted to cruiser command after shattering a privateer ambush at Barrow's Drift."
	},
	{
		"id": "marcus_okafor",
		"commander_name": "Marcus Okafor",
		"gender": "male",
		"portrait_id": "cmdr_marcus_okafor",
		"portrait_ids": [
			"cmdr_marcus_okafor",
			"cmdr_marcus_okafor_alt1",
			"cmdr_marcus_okafor_alt2",
			"cmdr_marcus_okafor_alt3",
			"cmdr_marcus_okafor_alt4",
			"cmdr_marcus_okafor_alt5"
		],
		"command_style": "diplomat",
		"bio": "Former Republic naval attache at Concordia Station. Hand-picked by Admiral Vance for sensitive treaty escorts along the Caledon junction."
	},
	{
		"id": "rowan_mercer",
		"commander_name": "Rowan Mercer",
		"gender": "non_binary",
		"portrait_id": "cmdr_rowan_mercer",
		"portrait_ids": [
			"cmdr_rowan_mercer",
			"cmdr_rowan_mercer_alt1",
			"cmdr_rowan_mercer_alt2",
			"cmdr_rowan_mercer_alt3",
			"cmdr_rowan_mercer_alt4",
			"cmdr_rowan_mercer_alt5"
		],
		"command_style": "tactician",
		"bio": "Recon frigate alumnus specializing in EMCON dark-drift approaches and passive gravitic triangulation in cluttered border systems."
	},
	{
		"id": "nadia_khoury",
		"commander_name": "Nadia Khoury",
		"gender": "female",
		"portrait_id": "cmdr_nadia_khoury",
		"portrait_ids": [
			"cmdr_nadia_khoury",
			"cmdr_nadia_khoury_alt1",
			"cmdr_nadia_khoury_alt2",
			"cmdr_nadia_khoury_alt3",
			"cmdr_nadia_khoury_alt4",
			"cmdr_nadia_khoury_alt5"
		],
		"command_style": "aggressor",
		"bio": "Decisive combat tactician who pioneered synchronized dual-broadside Time-on-Target drills at Highgate Fleet Yards."
	}
]

const PORTRAIT_IDS: Array[String] = [
	"cmdr_elena_vasquez",
	"cmdr_elena_vasquez_alt1",
	"cmdr_elena_vasquez_alt2",
	"cmdr_elena_vasquez_alt3",
	"cmdr_elena_vasquez_alt4",
	"cmdr_elena_vasquez_alt5",
	"cmdr_haruka_takahashi",
	"cmdr_haruka_takahashi_alt1",
	"cmdr_haruka_takahashi_alt2",
	"cmdr_haruka_takahashi_alt3",
	"cmdr_haruka_takahashi_alt4",
	"cmdr_haruka_takahashi_alt5",
	"cmdr_astrid_lindqvist",
	"cmdr_astrid_lindqvist_alt1",
	"cmdr_astrid_lindqvist_alt2",
	"cmdr_astrid_lindqvist_alt3",
	"cmdr_astrid_lindqvist_alt4",
	"cmdr_astrid_lindqvist_alt5",
	"cmdr_marcus_okafor",
	"cmdr_marcus_okafor_alt1",
	"cmdr_marcus_okafor_alt2",
	"cmdr_marcus_okafor_alt3",
	"cmdr_marcus_okafor_alt4",
	"cmdr_marcus_okafor_alt5",
	"cmdr_rowan_mercer",
	"cmdr_rowan_mercer_alt1",
	"cmdr_rowan_mercer_alt2",
	"cmdr_rowan_mercer_alt3",
	"cmdr_rowan_mercer_alt4",
	"cmdr_rowan_mercer_alt5",
	"cmdr_nadia_khoury",
	"cmdr_nadia_khoury_alt1",
	"cmdr_nadia_khoury_alt2",
	"cmdr_nadia_khoury_alt3",
	"cmdr_nadia_khoury_alt4",
	"cmdr_nadia_khoury_alt5"
]


static func get_portraits_for_preset(preset_index: int) -> Array[String]:
	var idx: int = clampi(preset_index, 0, PRESET_COMMANDERS.size() - 1)
	var raw: Variant = PRESET_COMMANDERS[idx].get("portrait_ids", [])
	var out: Array[String] = []
	if raw is Array:
		for item in raw:
			out.append(str(item))
	if out.is_empty():
		out.append(str(PRESET_COMMANDERS[idx].get("portrait_id", "cmdr_elena_vasquez")))
	return out

@export var commander_name: String = "Elena Vasquez"
@export var rank: String = "Captain"
@export var gender: String = "female"
@export var portrait_id: String = "cmdr_elena_vasquez"
@export var custom_portrait_path: String = ""
@export var command_style: String = "tactician"
@export var bio: String = ""


static func from_preset(preset_index: int) -> Resource:
	var idx: int = clampi(preset_index, 0, PRESET_COMMANDERS.size() - 1)
	var p: Dictionary = PRESET_COMMANDERS[idx]
	var prof = new()
	prof.commander_name = str(p.get("commander_name", "Elena Vasquez"))
	prof.rank = "Captain"
	prof.gender = str(p.get("gender", "female"))
	prof.portrait_id = str(p.get("portrait_id", "cmdr_elena_vasquez"))
	prof.custom_portrait_path = ""
	prof.command_style = str(p.get("command_style", "tactician"))
	prof.bio = str(p.get("bio", ""))
	return prof


func get_clean_name() -> String:
	var trimmed: String = commander_name.strip_edges()
	return trimmed if not trimmed.is_empty() else "Elena Vasquez"


func get_full_title() -> String:
	return "%s %s" % [rank, get_clean_name()]


func get_short_title() -> String:
	var prefix: String = "CAPT." if rank.to_lower() == "captain" else rank.to_upper()
	return "%s %s" % [prefix, get_clean_name().to_upper()]


func get_last_name() -> String:
	var parts: PackedStringArray = get_clean_name().split(" ", false)
	return parts[parts.size() - 1] if parts.size() > 0 else "Captain"


func get_gender_def() -> Dictionary:
	return GENDER_DEFS.get(gender, GENDER_DEFS["non_binary"])


func get_salutation() -> String:
	return str(get_gender_def().get("salutation", "Captain"))


func get_pronouns_label() -> String:
	return str(get_gender_def().get("pronouns", "They / Them"))


func get_style_def() -> Dictionary:
	return COMMAND_STYLES.get(command_style, COMMAND_STYLES["tactician"])


func get_style_title() -> String:
	return str(get_style_def().get("title", "THE TACTICIAN"))


func get_style_perk_short() -> String:
	return str(get_style_def().get("perk_short", "+8% EW Track Quality"))


func get_style_accent() -> Color:
	return get_style_def().get("accent", Color(0.32, 0.88, 1.0))


func get_ew_track_bonus() -> float:
	return float(get_style_def().get("ew_track_bonus", 0.0))


func get_reload_speed_mult() -> float:
	return float(get_style_def().get("reload_speed_mult", 1.0))


func get_energy_dps_mult() -> float:
	return float(get_style_def().get("energy_dps_mult", 1.0))


func get_sidewall_hp_mult() -> float:
	return float(get_style_def().get("sidewall_hp_mult", 1.0))


func get_pd_bonus() -> float:
	return float(get_style_def().get("pd_bonus", 0.0))


func get_dc_speed_mult() -> float:
	return float(get_style_def().get("dc_speed_mult", 1.0))


func get_starting_political_will() -> int:
	return int(get_style_def().get("starting_political_will", 0))


static func load_portrait_by_id(pid: String, custom_path: String = "") -> Texture2D:
	if pid == "cmdr_kenji_takahashi":
		pid = "cmdr_haruka_takahashi"
	if pid == "custom" and not custom_path.is_empty():
		var tex_custom: Texture2D = _load_external_image(custom_path)
		if tex_custom != null:
			return tex_custom
	for ext in [".png", ".jpg", ".jpeg", ".webp", ".svg"]:
		var rpath: String = "res://assets/portraits/commanders/%s%s" % [pid, ext]
		if ResourceLoader.exists(rpath):
			var loaded: Variant = load(rpath)
			if loaded is Texture2D:
				return loaded
		var abs_path: String = ProjectSettings.globalize_path(rpath)
		if FileAccess.file_exists(abs_path):
			var img_tex: Texture2D = _load_external_image(abs_path)
			if img_tex != null:
				return img_tex
	return null


static func _load_external_image(path: String) -> Texture2D:
	var resolved: String = ProjectSettings.globalize_path(path) if (path.begins_with("res://") or path.begins_with("user://")) else path
	if not FileAccess.file_exists(resolved):
		return null
	var img: Image = Image.new()
	var err: Error = img.load(resolved)
	if err != OK or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)


func load_portrait_texture() -> Texture2D:
	return load_portrait_by_id(portrait_id, custom_portrait_path)


func to_dict() -> Dictionary:
	return {
		"commander_name": get_clean_name(),
		"rank": rank,
		"gender": gender if GENDER_DEFS.has(gender) else "non_binary",
		"portrait_id": portrait_id,
		"custom_portrait_path": custom_portrait_path,
		"command_style": command_style if COMMAND_STYLES.has(command_style) else "tactician",
		"bio": bio
	}


static func from_dict(data: Dictionary) -> Resource:
	var prof = from_preset(0)
	if data.is_empty():
		return prof
	prof.commander_name = str(data.get("commander_name", prof.commander_name))
	prof.rank = str(data.get("rank", "Captain"))
	var g: String = str(data.get("gender", prof.gender))
	prof.gender = g if GENDER_DEFS.has(g) else "non_binary"
	prof.portrait_id = str(data.get("portrait_id", prof.portrait_id))
	prof.custom_portrait_path = str(data.get("custom_portrait_path", ""))
	var st: String = str(data.get("command_style", prof.command_style))
	prof.command_style = st if COMMAND_STYLES.has(st) else "tactician"
	prof.bio = str(data.get("bio", ""))
	return prof
