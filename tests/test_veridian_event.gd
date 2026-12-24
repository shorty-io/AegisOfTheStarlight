extends SceneTree

const CampaignStateScript = preload("res://scripts/campaign_state.gd")
const VeridianScene = preload("res://scenes/story_event_veridian.tscn")


func _initialize() -> void:
	var errors: Array[String] = []

	# 1. Verify CampaignState M02A -> Veridian event pending -> Mission 03 unlock -> save/load roundtrip
	var camp = CampaignStateScript.new()
	camp.save_enabled = false
	camp.record_mission_01_result("VICTORY", true, 900.0)
	camp.record_mission_02a_result("VICTORY", true, false, 1200.0)

	if not camp.veridian_event_pending:
		errors.append("Expected veridian_event_pending == true after M02A completion")
	if camp.veridian_event_seen:
		errors.append("Expected veridian_event_seen == false before playback completes")
	if not camp.is_mission_unlocked("story_veridian"):
		errors.append("Expected story_veridian to be unlocked after M02A")
	if not camp.is_mission_unlocked("mission_03"):
		errors.append("Expected mission_03 to be unlocked after M02A")
	if camp.active_mission_id != "mission_03":
		errors.append("Expected active_mission_id == 'mission_03', got '%s'" % camp.active_mission_id)

	var saved: Dictionary = camp.to_dict()
	var camp2 = CampaignStateScript.new()
	camp2.save_enabled = false
	camp2.from_dict(saved)
	if not camp2.veridian_event_pending:
		errors.append("Expected veridian_event_pending to survive to_dict/from_dict")

	camp2.mark_veridian_event_seen()
	if camp2.veridian_event_pending or not camp2.veridian_event_seen:
		errors.append("Expected mark_veridian_event_seen() to flip pending=false, seen=true")

	# 2. Verify StoryEventVeridian scene loads, has 14 beats, and every voice MP3 exists
	var ev = VeridianScene.instantiate()
	if ev == null:
		errors.append("Failed to instantiate story_event_veridian.tscn")
	else:
		ev.set_standalone_mode(false)
		root.add_child(ev)
		if ev._act_label == null:
			ev._ready()
		var beats: Array = ev.STORY_BEATS
		if beats.size() != 14:
			errors.append("Expected 14 story beats, got %d" % beats.size())
		for b in beats:
			var vid: String = str(b.get("voice_id", ""))
			var abs_p: String = ProjectSettings.globalize_path("res://assets/audio/voices/%s.mp3" % vid)
			if not FileAccess.file_exists(abs_p):
				errors.append("Missing voice MP3: %s" % abs_p)
			else:
				var raw: PackedByteArray = FileAccess.get_file_as_bytes(abs_p)
				if raw.size() < 4000:
					errors.append("Voice MP3 too small (%d bytes): %s" % [raw.size(), abs_p])
		# Step through all beats to verify zero runtime errors
		for i in range(beats.size()):
			ev._advance_to_beat(i)
			ev._process(0.1)
		ev._advance_to_beat(beats.size())
		if not ev._finished:
			errors.append("Expected story event _finished == true after final beat")
		ev.queue_free()

	camp.free()
	camp2.free()

	if errors.is_empty():
		print("PASS: test_veridian_event (CampaignState M02A->Veridian->M03 + 14 voiced beats + scene load)")
		quit(0)
	else:
		for e in errors:
			printerr("FAIL: " + e)
		quit(1)
