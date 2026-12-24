extends SceneTree

const CommanderProfileRef = preload("res://scripts/resources/commander_profile.gd")
const CampaignStateRef = preload("res://scripts/campaign_state.gd")
const CombatBridgeControllerRef = preload("res://scripts/combat/combat_bridge_controller.gd")
const MissionScenarioRef = preload("res://scripts/combat/mission_scenario.gd")

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("FAIL: " + msg)


func _initialize() -> void:
	_test_presets_and_serialization()
	_test_campaign_state_persistence()
	_test_command_style_perks()
	if _failures.is_empty():
		print("PASS: CommanderProfile, CampaignState persistence, and Command Style perks verified.")
		quit(0)
	else:
		print("FAILED %d commander profile checks." % _failures.size())
		quit(1)


func _test_presets_and_serialization() -> void:
	_assert(CommanderProfileRef.PRESET_COMMANDERS.size() == 6, "Expected 6 preset commanders")
	for i in range(CommanderProfileRef.PRESET_COMMANDERS.size()):
		var p = CommanderProfileRef.from_preset(i)
		_assert(not p.get_clean_name().is_empty(), "Preset %d has empty name" % i)
		_assert(CommanderProfileRef.GENDER_DEFS.has(p.gender), "Preset %d has invalid gender" % i)
		_assert(CommanderProfileRef.COMMAND_STYLES.has(p.command_style), "Preset %d has invalid style" % i)
		var tex: Texture2D = p.load_portrait_texture()
		_assert(tex != null, "Preset %d failed to load portrait %s" % [i, p.portrait_id])
		var group_ids: Array[String] = CommanderProfileRef.get_portraits_for_preset(i)
		_assert(group_ids.size() == 6, "Preset %d expected 6 portraits, got %d" % [i, group_ids.size()])
	_assert(CommanderProfileRef.PORTRAIT_IDS.size() == 36, "Expected 36 total portraits in PORTRAIT_IDS")
	for pid in CommanderProfileRef.PORTRAIT_IDS:
		var ptex: Texture2D = CommanderProfileRef.load_portrait_by_id(pid)
		_assert(ptex != null, "Failed to load portrait %s" % pid)

	var custom = CommanderProfileRef.from_preset(4)
	custom.commander_name = "Alex Vance"
	custom.gender = "non_binary"
	custom.command_style = "diplomat"
	_assert(custom.get_salutation() == "Captain", "Non-binary salutation should be Captain")
	_assert(custom.get_short_title() == "CAPT. ALEX VANCE", "Short title mismatch: " + custom.get_short_title())

	var roundtrip = CommanderProfileRef.from_dict(custom.to_dict())
	_assert(roundtrip.commander_name == "Alex Vance", "Roundtrip name mismatch")
	_assert(roundtrip.gender == "non_binary", "Roundtrip gender mismatch")
	_assert(roundtrip.command_style == "diplomat", "Roundtrip style mismatch")


func _test_campaign_state_persistence() -> void:
	var camp = CampaignStateRef.new()
	camp.save_enabled = false
	var dip = CommanderProfileRef.from_preset(3) # Marcus Okafor (diplomat)
	camp.set_commander_profile(dip, true)
	_assert(camp.has_commander_profile, "has_commander_profile should be true")
	_assert(camp.has_saved_campaign, "has_saved_campaign should be true")
	_assert(int(camp.faction_modifiers.get("RANS", {}).get("political_will", 0)) == 1, "Diplomat should grant +1 RANS political_will")

	var serialized: Dictionary = camp.to_dict()
	var camp2 = CampaignStateRef.new()
	camp2.save_enabled = false
	camp2.from_dict(serialized)
	_assert(camp2.has_commander_profile, "Loaded campaign should retain has_commander_profile")
	_assert(camp2.get_commander().commander_name == "Marcus Okafor", "Loaded campaign should retain commander name")
	_assert(camp2.get_commander().command_style == "diplomat", "Loaded campaign should retain command style")


func _test_command_style_perks() -> void:
	# Tactician: sensor boost
	var ctrl_tac = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_01(), 42)
	var base_sens: float = ctrl_tac.engine.get_unit("warspite").sensor_strength_passive
	ctrl_tac.apply_commander_profile(CommanderProfileRef.from_preset(0)) # tactician
	_assert(ctrl_tac.engine.get_unit("warspite").sensor_strength_passive > base_sens, "Tactician should boost passive sensor strength")

	# Daredevil: faster reload & higher energy DPS
	var ctrl_agg = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_01(), 42)
	var base_reload: float = ctrl_agg.engine.get_unit("warspite").strike_reload_seconds
	var base_dps: float = ctrl_agg.engine.get_unit("warspite").energy_dps
	ctrl_agg.apply_commander_profile(CommanderProfileRef.from_preset(2)) # aggressor
	_assert(ctrl_agg.engine.get_unit("warspite").strike_reload_seconds < base_reload, "Daredevil should reduce reload seconds")
	_assert(ctrl_agg.engine.get_unit("warspite").energy_dps > base_dps, "Daredevil should boost energy DPS")

	# Aegis: stronger sidewalls & PD
	var ctrl_grd = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_01(), 42)
	var base_sw: float = ctrl_grd.engine.get_unit("warspite").max_sidewall_hp
	var base_pd: float = ctrl_grd.engine.get_unit("warspite").base_pd_probability
	ctrl_grd.apply_commander_profile(CommanderProfileRef.from_preset(1)) # guardian
	_assert(ctrl_grd.engine.get_unit("warspite").max_sidewall_hp > base_sw, "Aegis should boost max sidewall HP")
	_assert(ctrl_grd.engine.get_unit("warspite").base_pd_probability > base_pd, "Aegis should boost PD probability")

	# Diplomat: faster Damage Control
	var ctrl_dip = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_01(), 42)
	ctrl_dip.apply_commander_profile(CommanderProfileRef.from_preset(3)) # diplomat
	_assert(ctrl_dip.eng_dc_speed_mult > 1.15, "Diplomat should boost Damage Control speed")
