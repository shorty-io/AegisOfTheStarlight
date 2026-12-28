extends SceneTree

const CampaignStateScript = preload("res://scripts/campaign_state.gd")
const ConcordiaScene = preload("res://scenes/story_event_concordia.tscn")


func _initialize() -> void:
	var errors: Array[String] = []

	# 1. Verify CampaignState M05 (Evidence branch) -> Concordia event pending -> save/load roundtrip
	var camp_ev = CampaignStateScript.new()
	camp_ev.save_enabled = false
	camp_ev.record_mission_05_result("VICTORY", true, true, 6, 950.0)

	if not camp_ev.m05_picket_escaped:
		errors.append("Expected m05_picket_escaped == true after M05 victory")
	if not camp_ev.m05_false_flag_proven:
		errors.append("Expected m05_false_flag_proven == true when false_flag_proven == true")
	if not camp_ev.concordia_event_pending:
		errors.append("Expected concordia_event_pending == true after M05 victory")
	if camp_ev.concordia_event_seen:
		errors.append("Expected concordia_event_seen == false before playback completes")
	if not camp_ev.is_mission_unlocked("story_concordia"):
		errors.append("Expected story_concordia to be unlocked after M05 victory")
	var mdef: Dictionary = camp_ev.get_mission_for_system("concordia")
	if str(mdef.get("id", "")) != "story_concordia":
		errors.append("Expected concordia system to expose story_concordia, got '%s'" % str(mdef.get("id", "")))

	var saved: Dictionary = camp_ev.to_dict()
	var camp_loaded = CampaignStateScript.new()
	camp_loaded.save_enabled = false
	camp_loaded.from_dict(saved)
	if not camp_loaded.concordia_event_pending:
		errors.append("Expected concordia_event_pending to survive to_dict/from_dict")
	if not camp_loaded.is_mission_unlocked("story_concordia"):
		errors.append("Expected story_concordia to remain unlocked after from_dict")

	camp_loaded.mark_concordia_event_seen()
	if camp_loaded.concordia_event_pending or not camp_loaded.concordia_event_seen:
		errors.append("Expected mark_concordia_event_seen() to flip pending=false, seen=true")

	# 2. Verify M05 (Suspicion branch) also queues Concordia event with m05_false_flag_proven == false
	var camp_sus = CampaignStateScript.new()
	camp_sus.save_enabled = false
	camp_sus.record_mission_05_result("VICTORY", true, false, 4, 1100.0)
	if camp_sus.m05_false_flag_proven:
		errors.append("Expected m05_false_flag_proven == false on suspicion branch")
	if not camp_sus.concordia_event_pending:
		errors.append("Expected concordia_event_pending == true on suspicion branch")

	# 3. Verify both stitched OGV files exist and are non-trivial
	for vpath in [
		"res://assets/video/story_concordia_evidence.ogv",
		"res://assets/video/story_concordia_suspicion.ogv"
	]:
		var abs_p: String = ProjectSettings.globalize_path(vpath)
		if not FileAccess.file_exists(abs_p):
			errors.append("Missing Concordia event video: %s" % abs_p)
		else:
			var raw: PackedByteArray = FileAccess.get_file_as_bytes(abs_p)
			if raw.size() < 200000:
				errors.append("Concordia event video unexpectedly small (%d bytes): %s" % [raw.size(), abs_p])

	# 4. Verify StoryEventConcordia scene instantiates and steps through both branches cleanly
	for branch in [true, false]:
		var ev = ConcordiaScene.instantiate()
		if ev == null:
			errors.append("Failed to instantiate story_event_concordia.tscn")
			continue
		ev.set_standalone_mode(false)
		root.add_child(ev)
		if ev._vote_banner == null:
			ev._ready()
		ev.set_evidence_branch(branch)
		var expected_path: String = ev.VIDEO_EVIDENCE_PATH if branch else ev.VIDEO_SUSPICION_PATH
		if ev.get_active_video_path() != expected_path:
			errors.append("Branch %s selected wrong video path: %s" % [str(branch), ev.get_active_video_path()])
		var cues: Array = ev.get_active_cues()
		if cues.size() != 4:
			errors.append("Expected 4 council cues on branch %s, got %d" % [str(branch), cues.size()])
		for t_sample in [0.5, 16.0, 31.0, 46.0]:
			ev._sync_cue(t_sample)
		if not ev._vote_banner.visible:
			errors.append("Expected vote banner visible during Act IV on branch %s" % str(branch))
		ev._on_video_finished()
		if not ev._finished:
			errors.append("Expected _finished == true after _on_video_finished on branch %s" % str(branch))
		ev.queue_free()

	camp_ev.free()
	camp_loaded.free()
	camp_sus.free()

	if errors.is_empty():
		print("PASS: test_concordia_event (CampaignState M05->Concordia + both OGV branches + 4-act cue/vote flow)")
		quit(0)
	else:
		for e in errors:
			printerr("FAIL: " + e)
		quit(1)
