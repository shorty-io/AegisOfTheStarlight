extends SceneTree

const CampaignStateScript = preload("res://scripts/campaign_state.gd")
const SectorMapViewScript = preload("res://scripts/sector_map_view.gd")

var _failures: Array[String] = []
var _ran: bool = false


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		printerr("[FAIL] " + msg)


func _process(_delta: float) -> bool:
	if _ran:
		return false
	_ran = true
	_test_campaign_get_missions_for_system()
	_test_sector_map_historical_modal()

	if _failures.is_empty():
		print("PASS: test_sector_atlas_history (all assertions passed)")
		quit(0)
	else:
		printerr("FAILED: test_sector_atlas_history (%d failures)" % _failures.size())
		quit(1)
	return true


func _test_campaign_get_missions_for_system() -> void:
	var camp = CampaignStateScript.new()
	camp.save_enabled = false

	# Initial state: only mission_01 on caledon
	var cal_initial: Array[Dictionary] = camp.get_missions_for_system("caledon")
	_assert(cal_initial.size() == 1, "Expected 1 mission on caledon initially, got %d" % cal_initial.size())
	_assert(str(cal_initial[0].get("id", "")) == "mission_01", "Expected mission_01 on caledon initially")

	# Progress through Act I & II so multiple systems have multiple missions
	camp.record_mission_01_result("VICTORY", true, 500.0)
	camp.record_mission_02a_result("VICTORY", true, true, 600.0)
	camp.mark_veridian_event_seen()
	camp.record_mission_03_result("VICTORY", true, 8, 700.0)
	camp.record_mission_04_result("VICTORY", 6, 7, 800.0)
	camp.record_mission_05_result("VICTORY", true, true, 6, 900.0)
	camp.mark_concordia_event_seen()
	camp.record_mission_06_result("VICTORY", true, true, true, 10, 1000.0)
	camp.mark_cinder_event_seen()
	camp.record_mission_07_result("VICTORY", 6, 1100.0)
	camp.record_mission_08_result("VICTORY", true, 0, 1200.0)
	camp.mark_dauntless_event_seen()

	# Caledon: mission_04 (newer) then mission_01 (older)
	var cal_all: Array[Dictionary] = camp.get_missions_for_system("caledon")
	_assert(cal_all.size() == 2, "Expected 2 missions on caledon, got %d" % cal_all.size())
	if cal_all.size() == 2:
		_assert(str(cal_all[0].get("id", "")) == "mission_04", "Expected mission_04 first on caledon, got %s" % str(cal_all[0].get("id", "")))
		_assert(str(cal_all[1].get("id", "")) == "mission_01", "Expected mission_01 second on caledon, got %s" % str(cal_all[1].get("id", "")))

	# New Geneva: mission_08, mission_05, mission_02b
	var ng_all: Array[Dictionary] = camp.get_missions_for_system("new_geneva")
	_assert(ng_all.size() == 3, "Expected 3 missions on new_geneva, got %d" % ng_all.size())
	if ng_all.size() == 3:
		_assert(str(ng_all[0].get("id", "")) == "mission_08", "Expected mission_08 first on new_geneva")
		_assert(str(ng_all[1].get("id", "")) == "mission_05", "Expected mission_05 second on new_geneva")
		_assert(str(ng_all[2].get("id", "")) == "mission_02b", "Expected mission_02b third on new_geneva")

	# Cinder: mission_09 (active/newest), story_cinder, then mission_06 (oldest)
	var cin_all: Array[Dictionary] = camp.get_missions_for_system("cinder")
	_assert(cin_all.size() == 3, "Expected 3 missions on cinder, got %d" % cin_all.size())
	if cin_all.size() == 3:
		_assert(str(cin_all[0].get("id", "")) == "mission_09", "Expected mission_09 first on cinder")
		_assert(str(cin_all[1].get("id", "")) == "story_cinder", "Expected story_cinder second on cinder")
		_assert(str(cin_all[2].get("id", "")) == "mission_06", "Expected mission_06 third on cinder")

	# Vespera: mission_07 (newer) then mission_03 (older)
	var ves_all: Array[Dictionary] = camp.get_missions_for_system("vespera")
	_assert(ves_all.size() == 2, "Expected 2 missions on vespera, got %d" % ves_all.size())
	if ves_all.size() == 2:
		_assert(str(ves_all[0].get("id", "")) == "mission_07", "Expected mission_07 first on vespera")
		_assert(str(ves_all[1].get("id", "")) == "mission_03", "Expected mission_03 second on vespera")

	# Backwards compatibility: get_mission_for_system returns index 0
	var primary_ng: Dictionary = camp.get_mission_for_system("new_geneva")
	_assert(str(primary_ng.get("id", "")) == "mission_08", "Expected get_mission_for_system('new_geneva') == 'mission_08'")

	camp.free()


func _test_sector_map_historical_modal() -> void:
	var camp: Node = get_root().get_node_or_null("CampaignState")
	if camp == null:
		camp = CampaignStateScript.new()
		camp.name = "CampaignState"
		camp.save_enabled = false
		get_root().add_child(camp)
	else:
		camp.save_enabled = false

	camp.record_mission_01_result("VICTORY", true, 500.0)
	camp.record_mission_02a_result("VICTORY", true, true, 600.0)
	camp.mark_veridian_event_seen()
	camp.record_mission_03_result("VICTORY", true, 8, 700.0)
	camp.record_mission_04_result("VICTORY", 6, 7, 800.0)
	camp.record_mission_05_result("VICTORY", true, true, 6, 900.0)
	camp.mark_concordia_event_seen()
	camp.record_mission_06_result("VICTORY", true, true, true, 10, 1000.0)
	camp.mark_cinder_event_seen()
	camp.record_mission_07_result("VICTORY", 6, 1100.0)
	camp.record_mission_08_result("VICTORY", true, 0, 1200.0)
	camp.mark_dauntless_event_seen()

	var smap = SectorMapViewScript.new()
	smap.set_overlay_mode(true)
	get_root().add_child(smap)
	if smap._sector_data == null:
		smap._ready()

	# Single-mission system (tarsis_reach -> mission_02a only): history button hidden
	smap._select_system("tarsis_reach")
	_assert(not smap._sys_history_button.visible, "Expected history button hidden on single-mission system tarsis_reach")

	# Multi-mission system (new_geneva -> mission_08 primary + mission_05 & mission_02b historical)
	smap._select_system("new_geneva")
	_assert(smap._selected_mission_id == "mission_08", "Expected primary mission on new_geneva to be mission_08")
	_assert(smap._sys_history_button.visible, "Expected history button visible on new_geneva")
	_assert(smap._sys_history_button.text.contains("(2)"), "Expected history button count (2), got '%s'" % smap._sys_history_button.text)

	# Open modal and verify cards
	smap._open_history_modal()
	_assert(smap._history_modal.visible, "Expected history modal to be visible after opening")
	_assert(smap._history_list_box.get_child_count() == 2, "Expected 2 historical mission cards, got %d" % smap._history_list_box.get_child_count())

	# Launch an older mission from the modal and verify signal & active_mission_id
	var launched: Array[String] = []
	smap.mission_launch_requested.connect(func(mid: String) -> void: launched.append(mid))
	smap._on_historical_mission_launch("mission_02b")
	_assert(not smap._history_modal.visible, "Expected history modal to close on launch")
	_assert(launched.size() == 1 and launched[0] == "mission_02b", "Expected mission_launch_requested('mission_02b'), got %s" % str(launched))
	_assert(camp.active_mission_id == "mission_02b", "Expected active_mission_id updated to mission_02b")

	smap.queue_free()
