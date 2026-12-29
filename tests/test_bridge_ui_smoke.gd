extends SceneTree

# Smoke test: boots the real Bridge scene for every campaign mission and drives
# the main UI flows (time steps, stations, alert, contact selection, EW scan).
# The runner should also treat any "SCRIPT ERROR" in stdout/stderr as a failure.

const MISSIONS: Array[String] = [
	"mission_01", "mission_02a", "mission_02b", "mission_03", "mission_04", "mission_05", "mission_06"
]
const STATIONS: Array[String] = ["ASTROGATOR", "EW", "FLAG COMMS", "ENGINEERING", "TACTICAL"]

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] " + msg)
	else:
		_failed += 1
		printerr("  [FAIL] " + msg)


func _run() -> void:
	var camp = root.get_node_or_null("CampaignState")
	_check(camp != null, "CampaignState autoload present")
	for mid in MISSIONS:
		print("--- Bridge smoke: %s ---" % mid)
		camp.save_enabled = false
		camp.active_mission_id = mid
		var scene = load("res://scenes/bridge_ui.tscn").instantiate()
		root.add_child(scene)
		await process_frame
		await process_frame
		_check(scene._combat_controller != null, "%s: CombatEngine controller attached" % mid)
		var expected_mid: String = "M" + mid.substr(8).to_upper()
		_check(str(scene._combat_controller.mission_id) == expected_mid, "%s: loaded scenario %s" % [mid, expected_mid])
		if is_instance_valid(scene._briefing_overlay):
			scene._briefing_overlay.visible = false
		if scene._action_window != null:
			scene._action_window.visible = true

		# Battle stations + every station view
		scene._toggle_alert()
		for st in STATIONS:
			scene._select_station(st)
			await process_frame
			_check(scene._selected_station == st, "%s: station %s selectable" % [mid, st])

		# Select every non-friendly unit (including still-hidden ones) to exercise the inspector
		var n_sel: int = 0
		for uid in scene._combat_controller.engine.units:
			var u = scene._combat_controller.engine.units[uid]
			if u.get_iff_name() != "FRIENDLY":
				scene._on_target_clicked(str(uid))
				n_sel += 1
		_check(n_sel > 0, "%s: selected %d contacts" % [mid, n_sel])

		# Run simulated time with UI refresh (~10 sim minutes at 30x)
		scene._paused = false
		scene._time_multiplier = 30.0
		var t0: float = scene._combat_controller.engine.sim_time
		for i in range(40):
			scene._process(0.5)
		_check(scene._combat_controller.engine.sim_time > t0, "%s: simulation advanced (t=%.0fs)" % [mid, scene._combat_controller.engine.sim_time])

		# EW scan + escort stance confirmation + misc buttons must not crash
		scene._scan_selected_transponder()
		var escorts: Array[Dictionary] = scene._combat_controller.get_friendly_escorts()
		if not escorts.is_empty():
			var e_uid: String = str(escorts[0]["unit_id"])
			var log_before: int = scene._session.cic_log.size()
			scene._set_escort_stance(e_uid, 1) # FORWARD_PICKET
			_check(scene._callout_panel.visible and scene._callout_msg_label.text.contains("picket"), "%s: picket order triggers bridge callout" % mid)
			_check(scene._session.cic_log.size() > log_before, "%s: picket order logs confirmation to CIC log" % mid)
			scene._set_escort_stance(e_uid, 2) # FLANK_HAMMER
			_check(scene._callout_msg_label.text.contains("flanking"), "%s: flank order triggers bridge callout" % mid)
			if scene._audio != null:
				_check(scene._audio._load_voice_mp3("escort_screen_ack") != null, "%s: escort_screen_ack.mp3 loads" % mid)
				_check(scene._audio._load_voice_mp3("escort_picket_ack") != null, "%s: escort_picket_ack.mp3 loads" % mid)
				_check(scene._audio._load_voice_mp3("escort_flank_ack") != null, "%s: escort_flank_ack.mp3 loads" % mid)
		scene._toggle_auto_pause()
		scene._toggle_auto_pause()
		scene._sync_all_ui()
		_check(true, "%s: UI flows completed without aborting" % mid)

		# Restart path
		scene._restart_mission(true)
		await process_frame
		_check(scene._combat_controller != null and scene._combat_controller.engine.sim_time < 1.0, "%s: restart reloads a fresh scenario" % mid)

		scene.queue_free()
		await process_frame

	print("BRIDGE_UI_SMOKE_TESTS: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
