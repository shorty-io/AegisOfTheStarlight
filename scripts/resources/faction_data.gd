class_name FactionData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var navy_prefix: String = ""
@export var alignment_role: String = ""
@export var color: Color = Color(0.45, 0.78, 0.96)
@export var description: String = ""

# 6 Core Strategic Stats (1-10 scale, GDD §4.2 & §4.4)
@export var industry: int = 5
@export var economy: int = 5
@export var rd_tier: int = 5
@export var sensor_ew: int = 5
@export var crew_quality: int = 5
@export var political_will: int = 5

# Campaign Story-Tree Modifiers (added dynamically to base stats, GDD §4.3)
@export var story_modifiers: Dictionary = {}


func get_effective_stat(stat_key: String) -> int:
	var base_val: int = int(get(stat_key))
	var mod_val: int = int(story_modifiers.get(stat_key, 0))
	return clampi(base_val + mod_val, 1, 10)


func get_stat_modifier(stat_key: String) -> int:
	return int(story_modifiers.get(stat_key, 0))


static func create_default_factions() -> Dictionary:
	var out: Dictionary = {}

	var rans = new()
	rans.id = "RANS"
	rans.display_name = "Republic of Alcyone"
	rans.navy_prefix = "RANS"
	rans.alignment_role = "Player Faction — Agile, High-Tech Maritime Republic"
	rans.color = Color(0.28, 0.78, 1.0)
	rans.description = "Quality-focused maritime republic fielding long-range multi-drive missiles, superior EW, and veteran cruiser task groups."
	rans.industry = 5
	rans.economy = 7
	rans.rd_tier = 8
	rans.sensor_ew = 8
	rans.crew_quality = 8
	rans.political_will = 6
	out["RANS"] = rans

	var vhn = new()
	vhn.id = "VHN"
	vhn.display_name = "Vaelor Hegemony"
	vhn.navy_prefix = "VHN"
	vhn.alignment_role = "Primary Enemy — Expansionist Industrial Dictatorship"
	vhn.color = Color(0.96, 0.30, 0.28)
	vhn.description = "Massive foundry-world dictatorship relying on heavy capital tonnage, dense hull armor, and relentless political will."
	vhn.industry = 9
	vhn.economy = 7
	vhn.rd_tier = 5
	vhn.sensor_ew = 4
	vhn.crew_quality = 5
	vhn.political_will = 8
	out["VHN"] = vhn

	var csdf = new()
	csdf.id = "CSDF"
	csdf.display_name = "Caledon"
	csdf.navy_prefix = "CSDF"
	csdf.alignment_role = "Strategic Neutral / Key Ally — Hyper-Junction Fortress"
	csdf.color = Color(0.32, 0.90, 0.68)
	csdf.description = "Wealthy northern hyper-junction trade hub protected by customs fortresses and covert outer-system sensor pickets."
	csdf.industry = 4
	csdf.economy = 8
	csdf.rd_tier = 7
	csdf.sensor_ew = 8
	csdf.crew_quality = 7
	csdf.political_will = 7
	out["CSDF"] = csdf

	var ksdf = new()
	ksdf.id = "KSDF"
	ksdf.display_name = "Kagura Commonwealth"
	ksdf.navy_prefix = "KSDF"
	ksdf.alignment_role = "Armed Neutral — Precision Industrial Enclave"
	ksdf.color = Color(0.66, 0.72, 1.0)
	ksdf.description = "Single-system binary fortress-enclave ruled by the Kagura Diet. Unmatched R&D Tier 9 point-defense and stealth engineering."
	ksdf.industry = 6
	ksdf.economy = 8
	ksdf.rd_tier = 9
	ksdf.sensor_ew = 8
	ksdf.crew_quality = 8
	ksdf.political_will = 5
	out["KSDF"] = ksdf

	var usfn = new()
	usfn.id = "USFN"
	usfn.display_name = "United Star Federation"
	usfn.navy_prefix = "USFN"
	usfn.alignment_role = "Galactic Superpower — Ancient Core-World Federation"
	usfn.color = Color(0.96, 0.84, 0.42)
	usfn.description = "Economic and numerical titan of human space. Frontier Patrol Fleets enforce treaty neutrality, though politically reluctant to intervene."
	usfn.industry = 10
	usfn.economy = 10
	usfn.rd_tier = 8
	usfn.sensor_ew = 6
	usfn.crew_quality = 5
	usfn.political_will = 3
	out["USFN"] = usfn

	var tdf = new()
	tdf.id = "TDF"
	tdf.display_name = "Talos Confederacy"
	tdf.navy_prefix = "TDF"
	tdf.alignment_role = "Contested Buffer Zone — Frontier League"
	tdf.color = Color(0.95, 0.64, 0.30)
	tdf.description = "Fractious coalition of frontier worlds caught between Republic diplomacy and Vaelor Hegemony expansion."
	tdf.industry = 3
	tdf.economy = 5
	tdf.rd_tier = 4
	tdf.sensor_ew = 5
	tdf.crew_quality = 4
	tdf.political_will = 3
	out["TDF"] = tdf

	var vsdf = new()
	vsdf.id = "VSDF"
	vsdf.display_name = "Veridian Free Republic"
	vsdf.navy_prefix = "VSDF"
	vsdf.alignment_role = "Neutral Buffer Republic — Alcyone Sovereignty Mandate"
	vsdf.color = Color(0.42, 0.88, 0.56)
	vsdf.description = "Sovereign neutral republic lying directly between New Geneva and Vaelor-occupied Oakhaven. Guaranteed by the Alcyone Veridian Charter and guarded by Oakhaven-facing orbital defense fortresses."
	vsdf.industry = 4
	vsdf.economy = 6
	vsdf.rd_tier = 5
	vsdf.sensor_ew = 6
	vsdf.crew_quality = 6
	vsdf.political_will = 8
	out["VSDF"] = vsdf

	var ashari = new()
	ashari.id = "ASHARI"
	ashari.display_name = "Ashari Syndicate"
	ashari.navy_prefix = "Privateers"
	ashari.alignment_role = "Lawless Wildcard — Mercenary Cartel & Raiders"
	ashari.color = Color(0.84, 0.44, 0.92)
	ashari.description = "Unflagged privateer cartel operating out of hidden nebula shipyards along the southern smuggler runs."
	ashari.industry = 3
	ashari.economy = 6
	ashari.rd_tier = 5
	ashari.sensor_ew = 6
	ashari.crew_quality = 6
	ashari.political_will = 4
	out["ASHARI"] = ashari

	return out
