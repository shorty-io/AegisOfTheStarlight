extends SceneTree

const CampaignStateScript = preload("res://scripts/campaign_state.gd")
const CinderScene = preload("res://scenes/story_event_cinder.tscn")


func _initialize() -> void:
	var errors: Array[String] = []

	# 1. Verify CampaignState M06 Victory -> Cinder coup event pending -> save/load roundtrip -> mark seen
	var camp = CampaignStateScript.new()
	camp.save_enabled = false
	camp.record_mission_05_result("VICTORY", true, true, 6, 900.0)
	camp.mark_concordia_event_seen()
	camp.record_mission_06_result("VICTORY", true, true, true, 10, 1050.0)

	if not camp.cinder_event_pending:
		errors.append("Expected cinder_event_pending == true after M06 victory")
	if camp.cinder_event_seen:
		errors.append("Expected cinder_event_seen == false before playback completes")
	if not camp.is_mission_unlocked("story_cinder"):
		errors.append("Expected story_cinder to be unlocked after M06 victory")
	if camp.active_mission_id != "story_cinder":
		errors.append("Expected active_mission_id == 'story_cinder', got '%s'" % camp.active_mission_id)
	var mdef: Dictionary = camp.get_mission_for_system("cinder")
	if str(mdef.get("id", "")) != "story_cinder":
		errors.append("Expected cinder system mission to resolve to 'story_cinder', got '%s'" % str(mdef.get("id", "")))

	var saved: Dictionary = camp.to_dict()
	var camp2 = CampaignStateScript.new()
	camp2.save_enabled = false
	camp2.from_dict(saved)
	if not camp2.cinder_event_pending:
		errors.append("Expected cinder_event_pending to survive to_dict/from_dict")
	if not camp2.is_mission_unlocked("story_cinder"):
		errors.append("Expected story_cinder unlock to survive to_dict/from_dict")

	camp2.mark_cinder_event_seen()
	if camp2.cinder_event_pending or not camp2.cinder_event_seen:
		errors.append("Expected mark_cinder_event_seen() to flip pending=false, seen=true")
	var vhn_ind_after_first: int = int(camp2.faction_modifiers.get("VHN", {}).get("industry", 0))
	if vhn_ind_after_first != 1:
		errors.append("Expected +1 VHN industry after Cinder coup, got %d" % vhn_ind_after_first)
	# Verify idempotency on replay
	camp2.mark_cinder_event_seen()
	if int(camp2.faction_modifiers.get("VHN", {}).get("industry", 0)) != vhn_ind_after_first:
		errors.append("Expected mark_cinder_event_seen() to be idempotent on faction modifiers")

	# 2. Verify StoryEventCinder scene loads, has 14 beats, all voice MP3s & video OGVs exist
	var ev = CinderScene.instantiate()
	if ev == null:
		errors.append("Failed to instantiate story_event_cinder.tscn")
	else:
		ev.set_standalone_mode(false)
		root.add_child(ev)
		if ev._act_label == null:
			ev._ready()
		var beats: Array = ev.STORY_BEATS
		if beats.size() != 14:
			errors.append("Expected 14 story beats, got %d" % beats.size())
		var video_count: int = 0
		for b in beats:
			var vid: String = str(b.get("voice_id", ""))
			var abs_p: String = ProjectSettings.globalize_path("res://assets/audio/voices/%s.mp3" % vid)
			if not FileAccess.file_exists(abs_p):
				errors.append("Missing voice MP3: %s" % abs_p)
			else:
				var raw: PackedByteArray = FileAccess.get_file_as_bytes(abs_p)
				if raw.size() < 4000:
					errors.append("Voice MP3 too small (%d bytes): %s" % [raw.size(), abs_p])
			var vpath: String = str(b.get("video_path", ""))
			if not vpath.is_empty():
				video_count += 1
				var abs_v: String = ProjectSettings.globalize_path(vpath)
				if not FileAccess.file_exists(abs_v):
					errors.append("Missing broadcast OGV video: %s" % abs_v)
				else:
					var vraw: PackedByteArray = FileAccess.get_file_as_bytes(abs_v)
					if vraw.size() < 100000:
						errors.append("Broadcast OGV too small (%d bytes): %s" % [vraw.size(), abs_v])
		if video_count != 3:
			errors.append("Expected 3 subspace video broadcasts in Cinder story event, got %d" % video_count)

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
		print("PASS: test_cinder_event (CampaignState M06->CinderCoup + 14 voiced beats + 3 OGV broadcasts + scene load)")
		quit(0)
	else:
		for e in errors:
			printerr("FAIL: " + e)
		quit(1)
