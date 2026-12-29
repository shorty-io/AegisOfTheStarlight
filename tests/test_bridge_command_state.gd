extends SceneTree

const BridgeState = preload("res://scripts/mission_01_bridge_state.gd")
const MissionDataScript = preload("res://scripts/resources/mission_data.gd")

var failures: int = 0


func _initialize() -> void:
	print("Running bridge command state tests.")
	var state = BridgeState.new()
	_check_near(state.get_sim_time_seconds(), 0.0, "Mission starts at T+0")
	_check_equal(
		state.get_available_contact_ids(),
		["ghost"],
		"Only the anomalous Ghost is visible at mission start"
	)

	var ghost_report: Dictionary = state.get_contact_report("ghost")
	_check(ghost_report.get("available", false), "Initial Ghost report is available")
	_check_near(
		ghost_report["observation_time_seconds"],
		-360.0,
		"Initial Ghost report is six minutes old"
	)
	_check(
		not state.issue_escort_screen_order(),
		"Escort-screen order requires Battle Stations"
	)
	var initial_picture: Dictionary = state.get_tactical_picture()
	var initial_positions: Array = initial_picture["friendly_positions"]

	state.toggle_alert_state()
	_check_equal(
		state.alert_state,
		1,
		"Alert toggle enters Battle Stations"
	)

	_check(state.issue_escort_screen_order(), "Escort-screen order queues once")
	_check_equal(
		state.screen_order_state,
		1,
		"Escort-screen order starts in transmission"
	)
	_check(not state.issue_escort_screen_order(), "Duplicate escort order is rejected")

	state.advance_frame(5.9, 10.0)
	_check_equal(
		state.screen_order_state,
		1,
		"Order remains in transmission before its one-minute resolution delay"
	)
	var positions_during_transmission: Array = state.get_tactical_picture()["friendly_positions"]
	_check_near(
		positions_during_transmission[1].x,
		initial_positions[1].x,
		"Escort does not maneuver before order delivery"
	)
	state.advance_frame(0.1, 10.0)
	_check_equal(
		state.screen_order_state,
		2,
		"Order activates after one simulated minute at 10x"
	)
	_check_near(
		state.get_tactical_picture()["friendly_positions"][1].x,
		initial_positions[1].x,
		"Escort starts moving on the fixed step after order delivery"
	)
	state.advance_frame(1.0, 10.0)
	_check(
		state.get_tactical_picture()["friendly_positions"][1].x > initial_positions[1].x,
		"Spitfire begins maneuvering toward its screen position"
	)

	var normal_run: Dictionary = _run_screen_maneuver(1.0, 0.5)
	var compressed_run: Dictionary = _run_screen_maneuver(10.0, 0.05)
	var normal_positions: Array = normal_run["friendly_positions"]
	var compressed_positions: Array = compressed_run["friendly_positions"]
	for index in range(normal_positions.size()):
		_check_near(
			normal_positions[index].x,
			compressed_positions[index].x,
			"Escort maneuver x-position is independent of time compression"
		)
		_check_near(
			normal_positions[index].y,
			compressed_positions[index].y,
			"Escort maneuver y-position is independent of time compression"
		)
	_check(
		normal_positions[1].x > normal_run["initial_positions"][1].x,
		"Escort makes measurable progress toward the screen position"
	)
	_check(
		normal_run["screen_formation_established"],
		"Escorts settle into the screen formation"
	)
	_check_equal(
		normal_run["screen_formation_established"],
		compressed_run["screen_formation_established"],
		"Formation state is independent of time compression"
	)

	var reveal_state = BridgeState.new()
	reveal_state.advance_frame(48.0, 10.0)
	_check_equal(
		reveal_state.get_available_contact_ids(),
		["ghost", "destroyers"],
		"Destroyer report appears at T+8 minutes"
	)
	var destroyer_report: Dictionary = reveal_state.get_contact_report("destroyers")
	_check_near(
		destroyer_report["observation_time_seconds"],
		360.0,
		"Destroyer report resolves to the T+6-minute reveal"
	)

	reveal_state.advance_frame(36.0, 10.0)
	_check_equal(
		reveal_state.get_available_contact_ids(),
		["ghost", "destroyers", "cruisers"],
		"Cruiser salvo report appears at T+14 minutes"
	)
	var cruiser_report: Dictionary = reveal_state.get_contact_report("cruisers")
	_check_near(
		cruiser_report["observation_time_seconds"],
		360.0,
		"Cruiser report resolves to the T+6-minute launch"
	)

	var normal_intercept: Dictionary = _run_counter_missile_scenario(1.0)
	var compressed_intercept: Dictionary = _run_counter_missile_scenario(10.0)
	_check(
		normal_intercept["can_fire_without_battle_stations"] == false,
		"Counter-missile requires Battle Stations"
	)
	_check(
		normal_intercept["fire_accepted"],
		"Counter-missile order queues after the confirmed report"
	)
	_check(
		normal_intercept["duplicate_fire_rejected"],
		"Duplicate counter-missile order is rejected"
	)
	_check_near(
		normal_intercept["launch_delay_seconds"],
		60.0,
		"Counter-missile order has a one-minute resolution delay"
	)
	_check(
		normal_intercept["intercept_eta_seconds"] < 720.0,
		"Counter-missile reaches the incoming missile before impact"
	)
	_check_near(
		normal_intercept["hit_probability"],
		0.8 * (8.0 / (8.0 + 2.0 + 1.0 + 1.0)),
		"EW-adjusted hit probability uses sensor, jammer, decoy, and noise"
	)
	_check(
		normal_intercept["status_before_fire"].contains("53%"),
		"Provisional hit probability is visible before firing"
	)
	_check(
		normal_intercept["counter_missile_state"] == 3
		or normal_intercept["counter_missile_state"] == 4,
		"Counter-missile resolves as a hit or miss"
	)
	_check(
		normal_intercept["enemy_missile_state"] == 1
		or normal_intercept["enemy_missile_state"] == 2,
		"Enemy salvo state reflects partial or full counter-missile interception"
	)
	if normal_intercept["counter_missile_state"] == 3:
		_check(
			normal_intercept["intercept_picture"].has("intercept_position_lm"),
			"Holotank data preserves a successful interception point"
		)
	else:
		_check(
			not normal_intercept["intercept_picture"].has("intercept_position_lm"),
			"A completely missed salvo does not show a successful interception point"
		)
	_check_near(
		normal_intercept["intercept_eta_seconds"],
		compressed_intercept["intercept_eta_seconds"],
		"Counter-missile solution is independent of time compression"
	)
	_check_equal(
		normal_intercept["enemy_missile_state"],
		compressed_intercept["enemy_missile_state"],
		"Intercept outcome is independent of time compression"
	)

	var saw_hit: bool = normal_intercept["salvo_summary"]["enemy_cm_intercepted"] > 0
	var saw_miss: bool = normal_intercept["salvo_summary"]["counter_misses"] > 0
	var saw_miss_impact: bool = normal_intercept["salvo_summary"]["enemy_impacted"] > 0
	for seed in range(1, 25):
		var seeded_run: Dictionary = _run_counter_missile_scenario(10.0, seed)
		var summary: Dictionary = seeded_run["salvo_summary"]
		saw_hit = saw_hit or summary["enemy_cm_intercepted"] > 0
		saw_miss = saw_miss or summary["counter_misses"] > 0
		saw_miss_impact = saw_miss_impact or summary["enemy_impacted"] > 0
		if saw_hit and saw_miss and saw_miss_impact:
			break
	_check(saw_hit, "Seeded counter-missile salvos can intercept incoming missiles")
	_check(saw_miss, "Seeded counter-missile salvos can have misses")
	_check(
		saw_miss_impact,
		"Unintercepted missiles in a salvo continue to impact"
	)

	var unopposed_state = BridgeState.new()
	unopposed_state.advance_frame(216.0, 10.0)
	_check(
		unopposed_state.enemy_missile_state == 3
		or unopposed_state.enemy_missile_state == 4,
		"Unopposed incoming salvos resolve by T+36 via PD or impact"
	)

	_run_interactive_ew_tests()
	_run_layered_defense_tests()
	_run_offensive_counterplay_tests()
	_run_multi_salvo_and_resource_tests()
	_run_staged_waves_and_magazine_tests()
	_run_astrogator_intercept_tests()
	_run_hyper_out_tests()
	_run_mission_objectives_and_cruiser_combat_tests()
	_run_engineering_tests()
	_run_combat_intensity_tests()
	_run_campaign_state_tests()
	_run_operation_starfall_tests()
	_run_ghost_trail_tests()

	if failures == 0:
		print("Bridge command state tests passed.")
		quit(0)
	else:
		push_error("%d bridge command state test(s) failed." % failures)
		quit(1)


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + description)


func _check_near(actual: float, expected: float, description: String) -> void:
	var tolerance: float = 1.0e-9 * maxf(1.0, absf(expected))
	_check(
		absf(actual - expected) <= tolerance,
		"%s (expected %s, got %s)" % [description, expected, actual]
	)


func _run_screen_maneuver(
	time_multiplier: float,
	real_frame_seconds: float
) -> Dictionary:
	var state = BridgeState.new()
	var initial_positions: Array = state.get_tactical_picture()["friendly_positions"]
	state.toggle_alert_state()
	state.issue_escort_screen_order()
	var remaining_seconds: float = 1800.0
	while remaining_seconds > 1.0e-9:
		var frame_seconds: float = minf(
			real_frame_seconds,
			remaining_seconds / time_multiplier
		)
		state.advance_frame(frame_seconds, time_multiplier)
		remaining_seconds -= frame_seconds * time_multiplier
	return {
		"initial_positions": initial_positions,
		"friendly_positions": state.get_tactical_picture()["friendly_positions"],
		"screen_formation_established": state.is_escort_screen_formation_established()
	}


func _run_counter_missile_scenario(
	time_multiplier: float,
	mission_seed: int = 20261213
) -> Dictionary:
	var state = BridgeState.new(mission_seed)
	state.advance_frame(840.0 / time_multiplier, time_multiplier)
	var missile_tracks: Array = state.get_tactical_picture()["missile_tracks"]
	_check_equal(
		missile_tracks.size(),
		4,
		"Confirmed launch adds all 4 incoming salvo missiles to the tactical picture"
	)
	var can_fire_without_battle_stations: bool = state.can_fire_counter_missile()
	var status_before_fire: String = state.get_counter_missile_status_text()
	state.toggle_alert_state()
	var fire_accepted: bool = state.fire_counter_missile()
	var duplicate_fire_rejected: bool = not state.fire_counter_missile()
	var launch_delay_seconds: float = state.get_counter_missile_transmission_remaining_seconds()
	state.advance_frame(
		(launch_delay_seconds + 1.0) / time_multiplier,
		time_multiplier
	)
	_check_equal(
		state.get_tactical_picture()["missile_tracks"].size(),
		8,
		"All 4 incoming and 4 counter-missile tracks appear while the salvo is in flight"
	)
	var intercept_eta_seconds: float = state.get_counter_missile_intercept_remaining_seconds()
	state.advance_frame(
		(intercept_eta_seconds + 2.0) / time_multiplier,
		time_multiplier
	)
	var enemy_missile_state_after_intercept: int = state.enemy_missile_state
	if state.enemy_missile_state == 1:
		state.advance_frame(
			(720.0 - intercept_eta_seconds) / time_multiplier,
			time_multiplier
		)
	return {
		"can_fire_without_battle_stations": can_fire_without_battle_stations,
		"status_before_fire": status_before_fire,
		"fire_accepted": fire_accepted,
		"duplicate_fire_rejected": duplicate_fire_rejected,
		"launch_delay_seconds": launch_delay_seconds,
		"intercept_eta_seconds": intercept_eta_seconds,
		"hit_probability": state.get_counter_missile_hit_probability(),
		"enemy_missile_state_after_intercept": enemy_missile_state_after_intercept,
		"enemy_missile_state_after_impact": state.enemy_missile_state,
		"enemy_missile_state": enemy_missile_state_after_intercept,
		"counter_missile_state": state.counter_missile_state,
		"salvo_summary": state.get_salvo_summary(),
		"intercept_picture": state.get_tactical_picture()
	}


func _run_interactive_ew_tests() -> void:
	var ew_state = BridgeState.new()
	var baseline_ew: Dictionary = ew_state.get_ew_summary()
	_check_equal(baseline_ew["sensor_mode"], "PASSIVE", "Sensors start in passive mode")
	_check(not baseline_ew["task_group_exposed"], "Task group starts unexposed")
	_check(not baseline_ew["enemy_counter_ew_active"], "Enemy counter-EW starts inactive")
	var passive_probability: float = baseline_ew["hit_probability"]
	var passive_ghost: Dictionary = ew_state.get_contact_report("ghost")

	_check(
		ew_state.toggle_sensor_mode(),
		"Active sensor toggle is allowed in Cruise Condition"
	)
	_check(
		not ew_state.toggle_sensor_mode(),
		"Duplicate sensor mode toggle is rejected while transmitting"
	)
	_check_equal(
		ew_state.get_sensor_order_status(),
		"TRANSMITTING",
		"Sensor order starts in transmission"
	)

	ew_state.advance_frame(5.9, 10.0)
	_check_equal(
		ew_state.get_sensor_mode_name(),
		"PASSIVE",
		"Sensors remain passive before the 60-second order delay completes"
	)

	ew_state.advance_frame(0.1, 10.0)
	var active_ew: Dictionary = ew_state.get_ew_summary()
	_check_equal(active_ew["sensor_mode"], "ACTIVE", "Sensors switch to active after 60 seconds")
	_check(active_ew["task_group_exposed"], "Active sensors expose the task group's emissions")
	_check(
		not active_ew["enemy_counter_ew_active"],
		"Enemy counter-EW does not activate before light delay"
	)
	_check(
		active_ew["hit_probability"] > passive_probability,
		"Active sensors improve counter-missile hit probability before counter-EW"
	)
	_check_near(
		active_ew["hit_probability"],
		0.8 * (16.0 / (16.0 + 2.0 + 1.0 + 1.0)),
		"Active sensor hit probability matches expected formula"
	)

	var active_ghost: Dictionary = ew_state.get_contact_report("ghost")
	_check_near(
		active_ghost["uncertainty_light_minutes"],
		passive_ghost["uncertainty_light_minutes"] * 0.5,
		"Active sensors tighten contact uncertainty"
	)
	var ghost_compare_passive = BridgeState.new()
	ghost_compare_passive.advance_frame(6.0, 10.0)
	var ghost_at_60_passive: Dictionary = ghost_compare_passive.get_contact_report("ghost")
	_check_near(
		active_ghost["ghost_position_lm"].x,
		ghost_at_60_passive["ghost_position_lm"].x,
		"Active sensors do not alter historical Ghost x-position"
	)
	_check_near(
		active_ghost["ghost_position_lm"].y,
		ghost_at_60_passive["ghost_position_lm"].y,
		"Active sensors do not alter historical Ghost y-position"
	)

	ew_state.advance_frame(11.9, 10.0)
	_check(
		not ew_state.enemy_counter_ew_active,
		"Enemy counter-EW waits for the full light-speed delay"
	)
	ew_state.advance_frame(0.1, 10.0)
	var counter_ew: Dictionary = ew_state.get_ew_summary()
	_check(
		counter_ew["enemy_counter_ew_active"],
		"Enemy counter-EW activates after light delay from active emissions"
	)
	_check(
		counter_ew["hit_probability"] < active_ew["hit_probability"],
		"Enemy counter-EW lowers hit probability"
	)
	_check_near(
		counter_ew["hit_probability"],
		0.8 * (16.0 / (16.0 + 6.0 + 1.0 + 1.0)),
		"Counter-EW hit probability reflects increased enemy jamming"
	)

	_check(ew_state.toggle_sensor_mode(), "Player can switch back to passive sensors")
	ew_state.advance_frame(6.0, 10.0)
	var passive_after_exposed: Dictionary = ew_state.get_ew_summary()
	_check_equal(
		passive_after_exposed["sensor_mode"],
		"PASSIVE",
		"Sensors return to passive after 60-second order delay"
	)
	_check(
		passive_after_exposed["hit_probability"] < passive_probability,
		"Returning to passive while enemy counter-EW is active yields lower hit chance than stealth passive"
	)

	var mono_state = BridgeState.new()
	var prob_base: float = mono_state.get_counter_missile_hit_probability()
	mono_state.set_enemy_ew_strengths(4.0, 1.0)
	var prob_more_jam: float = mono_state.get_counter_missile_hit_probability()
	mono_state.set_enemy_ew_strengths(4.0, 3.0)
	var prob_more_decoy: float = mono_state.get_counter_missile_hit_probability()
	_check(
		prob_more_jam <= prob_base and prob_more_jam < prob_base,
		"Increasing enemy jamming cannot improve hit probability"
	)
	_check(
		prob_more_decoy <= prob_more_jam and prob_more_decoy < prob_more_jam,
		"Increasing enemy decoys cannot improve hit probability"
	)

	var prefire_active = BridgeState.new()
	prefire_active.advance_frame(78.0, 10.0)
	prefire_active.toggle_sensor_mode()
	prefire_active.advance_frame(6.0, 10.0)
	_check(
		prefire_active.get_counter_missile_status_text().contains("64%"),
		"Updated active-sensor hit probability is visible before firing"
	)

	var ew_1x: Dictionary = _run_ew_compression_scenario(1.0)
	var ew_10x: Dictionary = _run_ew_compression_scenario(10.0)
	_check_equal(
		ew_1x["sensor_mode"],
		ew_10x["sensor_mode"],
		"Sensor mode transition is independent of time compression"
	)
	_check_equal(
		ew_1x["enemy_counter_ew_active"],
		ew_10x["enemy_counter_ew_active"],
		"Enemy counter-EW timing is independent of time compression"
	)
	_check_near(
		ew_1x["hit_probability"],
		ew_10x["hit_probability"],
		"EW hit probability is independent of time compression"
	)


func _run_ew_compression_scenario(time_multiplier: float) -> Dictionary:
	var state = BridgeState.new()
	state.toggle_sensor_mode()
	var total_sim_seconds: float = 180.0
	var step_sim_seconds: float = 1.0
	var elapsed: float = 0.0
	while elapsed < total_sim_seconds - 1.0e-9:
		state.advance_frame(step_sim_seconds / time_multiplier, time_multiplier)
		elapsed += step_sim_seconds
	return state.get_ew_summary()


func _run_layered_defense_tests() -> void:
	# Auto-pause at T+14:00
	var ap_state = BridgeState.new()
	ap_state.advance_frame(83.9, 10.0)
	_check_equal(
		ap_state.consume_auto_pause_reason(),
		"",
		"Auto-pause does not fire before T+14:00"
	)
	ap_state.advance_frame(0.1, 10.0)
	_check(
		ap_state.consume_auto_pause_reason().contains("T+14:00"),
		"Auto-pause triggers at confirmed salvo warning (T+14:00)"
	)
	_check_equal(
		ap_state.consume_auto_pause_reason(),
		"",
		"Auto-pause reason clears once consumed"
	)

	var ap_off_state = BridgeState.new()
	ap_off_state.toggle_auto_pause_on_salvo_warning()
	ap_off_state.advance_frame(85.0, 10.0)
	_check_equal(
		ap_off_state.consume_auto_pause_reason(),
		"",
		"Auto-pause does not trigger when disabled"
	)

	# Sidewall presentation order & directional damage
	var aspect_state = BridgeState.new()
	_check_equal(
		aspect_state.get_presented_aspect_name(),
		"FORE",
		"Warspite begins bow-on with unshielded Fore throat presented"
	)
	_check(
		not aspect_state.order_present_aspect(BridgeState.PresentedAspect.PORT),
		"Sidewall roll order requires Battle Stations"
	)
	aspect_state.toggle_alert_state()
	_check(
		aspect_state.order_present_aspect(BridgeState.PresentedAspect.PORT),
		"Sidewall roll order queues under Battle Stations"
	)
	_check(
		not aspect_state.order_present_aspect(BridgeState.PresentedAspect.STARBOARD),
		"Duplicate aspect order is rejected while transmitting"
	)
	aspect_state.advance_frame(5.9, 10.0)
	_check_equal(
		aspect_state.get_presented_aspect_name(),
		"FORE",
		"Aspect does not change before the 60-second order delay"
	)
	aspect_state.advance_frame(0.1, 10.0)
	_check_equal(
		aspect_state.get_presented_aspect_name(),
		"PORT",
		"Port sidewall is presented after 60-second order delay"
	)

	aspect_state.apply_missile_impact_damage(65.0)
	_check_near(
		aspect_state.warspite_port_sidewall_hp,
		35.0,
		"Port sidewall absorbs incoming missile damage"
	)
	_check_near(
		aspect_state.warspite_hull_hp,
		100.0,
		"Intact sidewall prevents hull damage"
	)
	_check_equal(
		aspect_state.last_defense_outcome,
		"SIDEWALL_ABSORBED",
		"Sidewall absorption sets defense outcome"
	)

	var throat_state = BridgeState.new()
	throat_state.apply_missile_impact_damage(65.0)
	_check_near(
		throat_state.warspite_hull_hp,
		35.0,
		"Unshielded Fore throat hit damages hull directly"
	)
	_check_near(
		throat_state.warspite_port_sidewall_hp,
		100.0,
		"Unshielded throat hit does not deplete port sidewall"
	)
	_check_equal(
		throat_state.last_defense_outcome,
		"HULL_DAMAGED",
		"Throat hit records hull damage outcome"
	)
	throat_state.apply_missile_impact_damage(65.0)
	_check_near(
		throat_state.warspite_hull_hp,
		0.0,
		"Lethal hull damage clamps hull HP to zero"
	)
	_check_equal(
		throat_state.get_mission_outcome_name(),
		"DEFEAT",
		"Zero hull HP triggers mission defeat"
	)

	# Escort screen PD bonus
	var pd_state = BridgeState.new()
	_check_near(
		pd_state.get_point_defense_probability(),
		0.25,
		"Base PD intercept probability is 25% without escort screen"
	)
	pd_state.toggle_alert_state()
	pd_state.issue_escort_screen_order()
	pd_state.advance_frame(150.0, 10.0)
	_check(
		pd_state.is_escort_screen_formation_established(),
		"Escort screen establishes before salvo impact"
	)
	_check_near(
		pd_state.get_point_defense_probability(),
		0.60,
		"Established escort screen boosts PD intercept probability to 60%"
	)

	# Seeded PD intercept and sidewall-absorbed impact + 1x/10x invariance
	var saw_pd_intercept: bool = false
	var saw_sidewall_absorb: bool = false
	for seed in range(1, 30):
		var run = _run_layered_defense_scenario(10.0, seed, true)
		if run["enemy_pd_intercepted"] > 0:
			saw_pd_intercept = true
		if run["last_defense_outcome"] == "SIDEWALL_ABSORBED":
			saw_sidewall_absorb = true
		if saw_pd_intercept and saw_sidewall_absorb:
			break
	_check(saw_pd_intercept, "Point defense can intercept an incoming missile")
	_check(saw_sidewall_absorb, "A presented sidewall absorbs a missile that penetrates PD")

	var defense_1x: Dictionary = _run_layered_defense_scenario(1.0, 20261213, true)
	var defense_10x: Dictionary = _run_layered_defense_scenario(10.0, 20261213, true)
	_check_equal(
		defense_1x["enemy_missile_state"],
		defense_10x["enemy_missile_state"],
		"Layered defense outcome is independent of time compression"
	)
	_check_near(
		defense_1x["port_sidewall_hp"],
		defense_10x["port_sidewall_hp"],
		"Sidewall integrity after impact is independent of time compression"
	)
	_check_near(
		defense_1x["hull_hp"],
		defense_10x["hull_hp"],
		"Hull integrity after impact is independent of time compression"
	)


func _run_layered_defense_scenario(
	time_multiplier: float,
	mission_seed: int,
	present_port: bool
) -> Dictionary:
	var state = BridgeState.new(mission_seed)
	state.toggle_alert_state()
	state.issue_escort_screen_order()
	if present_port:
		state.order_present_aspect(BridgeState.PresentedAspect.PORT)
	var total_sim_seconds: float = 1560.0
	var step_sim_seconds: float = 1.0
	var elapsed: float = 0.0
	while elapsed < total_sim_seconds - 1.0e-9:
		state.advance_frame(step_sim_seconds / time_multiplier, time_multiplier)
		elapsed += step_sim_seconds
	return {
		"enemy_missile_state": state.enemy_missile_state,
		"enemy_pd_intercepted": state.get_salvo_summary()["enemy_pd_intercepted"],
		"last_defense_outcome": state.last_defense_outcome,
		"port_sidewall_hp": state.warspite_port_sidewall_hp,
		"hull_hp": state.warspite_hull_hp
	}


func _run_offensive_counterplay_tests() -> void:
	var state = BridgeState.new()
	state.toggle_alert_state()
	_check(
		not state.can_fire_offensive_salvo(),
		"Offensive salvo cannot fire before destroyer reveal at T+08:00"
	)

	var unready_state = BridgeState.new()
	unready_state.advance_frame(48.0, 10.0)
	_check(
		not unready_state.can_fire_offensive_salvo(),
		"Offensive salvo requires Battle Stations after T+08:00"
	)

	var normal_run: Dictionary = _run_offensive_scenario(1.0, 20261213)
	var compressed_run: Dictionary = _run_offensive_scenario(10.0, 20261213)
	_check(normal_run["fire_accepted"], "Offensive salvo queues after T+08:00 under Battle Stations")
	_check(normal_run["duplicate_rejected"], "Duplicate offensive salvo order is rejected")
	_check_near(
		normal_run["launch_delay_seconds"],
		60.0,
		"Offensive salvo order has a 60-second transmission delay"
	)
	_check(
		normal_run["has_offensive_track"],
		"In-flight offensive salvo appears on the holotank"
	)
	_check(
		normal_run["arrival_sim_time"] < BridgeState.FORWARD_WING_WINDOW_END_SECONDS,
		"Offensive salvo arrives before the T+24:00 forward-wing window closes"
	)
	_check(
		normal_run["guidance_accel"] <= BridgeState.MISSILE_MAX_LATERAL_ACCELERATION_MPS2,
		"Offensive missile PN guidance acceleration remains bounded"
	)
	_check_near(
		normal_run["eta_seconds"],
		compressed_run["eta_seconds"],
		"Offensive salvo ETA is independent of time compression"
	)
	_check_equal(
		normal_run["offensive_state"],
		compressed_run["offensive_state"],
		"Offensive salvo outcome is independent of time compression"
	)

	var saw_hit: bool = false
	var saw_miss: bool = false
	var saw_ew_boost: bool = false
	for seed in range(1, 25):
		var run: Dictionary = _run_offensive_scenario(10.0, seed)
		if run["offensive_state"] == BridgeState.OffensiveMissileState.HIT:
			saw_hit = true
			if run["counter_hit_prob_after"] > run["counter_hit_prob_before"]:
				saw_ew_boost = true
		elif run["offensive_state"] == BridgeState.OffensiveMissileState.MISSED:
			saw_miss = true
		if saw_hit and saw_miss and saw_ew_boost:
			break
	_check(saw_hit, "Seeded offensive salvo can defeat the forward destroyer wing")
	_check(saw_miss, "Seeded offensive salvo can miss the forward destroyer wing")
	_check(
		saw_ew_boost,
		"Defeating the forward destroyer wing reduces enemy jamming and improves counter-missile hit chance"
	)


func _run_offensive_scenario(
	time_multiplier: float,
	mission_seed: int
) -> Dictionary:
	var state = BridgeState.new(mission_seed)
	state.advance_frame(480.0 / time_multiplier, time_multiplier)
	state.toggle_alert_state()
	var counter_prob_before: float = state.get_counter_missile_hit_probability()
	var fire_accepted: bool = state.fire_offensive_salvo()
	var duplicate_rejected: bool = not state.fire_offensive_salvo()
	var launch_delay: float = state.get_offensive_salvo_transmission_remaining_seconds()
	state.advance_frame((launch_delay + 1.0) / time_multiplier, time_multiplier)
	var eta_seconds: float = state.get_offensive_salvo_eta_remaining_seconds()
	var has_offensive_track: bool = false
	for track in state.get_tactical_picture()["missile_tracks"]:
		if track["kind"] == "OFFENSIVE":
			has_offensive_track = true
	var guidance_accel: float = state.get_last_offensive_guidance_accel_mps2()
	state.advance_frame((eta_seconds + 2.0) / time_multiplier, time_multiplier)
	return {
		"fire_accepted": fire_accepted,
		"duplicate_rejected": duplicate_rejected,
		"launch_delay_seconds": launch_delay,
		"eta_seconds": eta_seconds,
		"arrival_sim_time": state.get_sim_time_seconds(),
		"has_offensive_track": has_offensive_track,
		"guidance_accel": guidance_accel,
		"offensive_state": state.offensive_missile_state,
		"counter_hit_prob_before": counter_prob_before,
		"counter_hit_prob_after": state.get_counter_missile_hit_probability()
	}


func _run_multi_salvo_and_resource_tests() -> void:
	# Reactive escort screen ordered at T+14:00 establishes before T+26:00
	var reactive_state = BridgeState.new()
	reactive_state.advance_frame(84.0, 10.0)
	reactive_state.toggle_alert_state()
	reactive_state.issue_escort_screen_order()
	reactive_state.advance_frame(70.0, 10.0)
	_check(
		reactive_state.is_escort_screen_formation_established(),
		"Reactive escort screen ordered at T+14:00 establishes before T+26:00 impact"
	)

	# 120-missile scale validation via custom MissionData Resource (60 incoming + 60 CM)
	var custom_mission = MissionDataScript.create_mission_01_default(424242)
	custom_mission.enemy_missile_data.salvo_size = 60
	custom_mission.counter_missile_data.salvo_size = 60
	custom_mission.flank_salvo_size = 0
	custom_mission.wave_2_salvo_size = 0
	var scale_state = BridgeState.new(424242, custom_mission)
	scale_state.advance_frame(84.0, 10.0)
	_check_equal(
		scale_state.get_tactical_picture()["missile_tracks"].size(),
		60,
		"Custom MissionData spawns 60 incoming salvo missiles"
	)
	scale_state.toggle_alert_state()
	scale_state.fire_counter_missile()
	scale_state.advance_frame(6.1, 10.0)
	_check_equal(
		scale_state.get_tactical_picture()["missile_tracks"].size(),
		120,
		"120 simultaneous guided missiles (60 incoming + 60 CM) track cleanly"
	)
	scale_state.advance_frame(70.0, 10.0)
	var summary: Dictionary = scale_state.get_salvo_summary()
	_check_equal(
		summary["enemy_cm_intercepted"] + summary["enemy_pd_intercepted"] + summary["enemy_impacted"],
		60,
		"All 60 incoming missiles resolve deterministically across CM, PD, and impact"
	)
	_check_equal(
		summary["enemy_inbound"],
		0,
		"Zero inbound missiles remain after T+26:00 resolution"
	)


func _run_staged_waves_and_magazine_tests() -> void:
	# 1. Surviving forward destroyers launch flanking salvo at T+20:00 (reported T+22:00)
	var flank_state = BridgeState.new(20261213)
	flank_state.advance_frame(84.0, 10.0)
	flank_state.consume_auto_pause_reason()
	flank_state.advance_frame(36.0, 10.0) # T+20:00
	_check(
		flank_state.flank_salvo_launched,
		"Surviving forward destroyer wing launches flanking salvo at T+20:00"
	)
	_check_equal(
		flank_state.get_enemy_ai_state_name(),
		"FLANK_STRIKE",
		"Enemy AI transitions to FLANK_STRIKE when destroyers launch"
	)
	flank_state.advance_frame(12.0, 10.0) # T+22:00
	_check(
		flank_state.consume_auto_pause_reason().contains("T+22:00"),
		"Flanking destroyer salvo triggers auto-pause at T+22:00"
	)
	flank_state.advance_frame(12.0, 10.0) # T+24:00
	_check(
		flank_state.consume_auto_pause_reason().contains("T+24:00"),
		"Cruiser Wave 2 triggers auto-pause at T+24:00"
	)

	# 2. Defeating forward destroyers before T+20:00 prevents flanking salvo
	var prevented_state = BridgeState.new(20261213)
	prevented_state.forward_wing_defeated = true
	prevented_state.advance_frame(120.0, 10.0) # T+20:00
	_check(
		prevented_state.flank_salvo_prevented and not prevented_state.flank_salvo_launched,
		"Defeating forward destroyers before T+20:00 prevents the flanking salvo"
	)

	# 3. Magazine expenditure, reload cooldown, Wave 2 counter-salvo, and debriefing summary
	var mag_state = BridgeState.new(20261213)
	mag_state.toggle_alert_state()
	mag_state.order_present_aspect(BridgeState.PresentedAspect.PORT)
	mag_state.issue_escort_screen_order()
	mag_state.forward_wing_defeated = true
	mag_state.advance_frame(84.0, 10.0) # T+14:00 Wave 1 reported
	_check_equal(
		mag_state.counter_salvos_remaining,
		2,
		"Spitfire starts with 2 counter-missile salvo charges"
	)
	_check(mag_state.fire_counter_missile(), "Spitfire fires CM salvo #1 against Wave 1")
	_check_equal(
		mag_state.counter_salvos_remaining,
		1,
		"Firing CM salvo #1 decrements remaining magazine charges"
	)
	mag_state.advance_frame(6.0, 10.0) # T+15:00 launch
	_check(
		mag_state.get_counter_reload_remaining_seconds() > 0.0,
		"CM tube reload timer starts after launch"
	)
	mag_state.advance_frame(54.0, 10.0) # T+24:00 Wave 2 reported, reload finished
	_check_near(
		mag_state.get_counter_reload_remaining_seconds(),
		0.0,
		"CM tubes finish reloading before Wave 2 arrives at T+24:00"
	)
	_check(
		mag_state.fire_counter_missile(),
		"Spitfire fires CM salvo #2 against Wave 2 after reload"
	)
	_check_equal(
		mag_state.counter_salvos_remaining,
		0,
		"Firing CM salvo #2 depletes Spitfire CM magazines"
	)
	mag_state.advance_frame(72.0, 10.0) # T+36:00 Wave 2 resolved
	var debrief: Dictionary = mag_state.get_debriefing_summary()
	_check_equal(
		debrief["enemy_total"],
		8,
		"Debriefing accounts for all 8 cruiser missiles across Wave 1 and Wave 2"
	)
	_check_equal(
		debrief["counter_salvos_used"],
		2,
		"Debriefing tracks both expended counter-missile salvos"
	)


func _run_astrogator_intercept_tests() -> void:
	var state = BridgeState.new(20261213)
	_check(
		not state.can_plot_cruiser_intercept() and state.get_intercept_options().is_empty(),
		"Astrogator does not plot cruiser intercepts before cruisers are reported at T+14:00"
	)
	state.advance_frame(84.0, 10.0) # T+14:00
	var options: Array[Dictionary] = state.get_intercept_options()
	_check_equal(
		options.size(),
		3,
		"Astrogator generates 3 intercept options once cruisers are reported"
	)
	_check(
		not state.order_intercept_course(BridgeState.InterceptCourse.BROADSIDE_CLOSURE),
		"Intercept course order requires Battle Stations"
	)
	state.toggle_alert_state()
	_check(
		state.order_intercept_course(BridgeState.InterceptCourse.BROADSIDE_CLOSURE),
		"Broadside closure intercept queues under Battle Stations"
	)
	_check_equal(
		state.get_intercept_order_status(),
		"TRANSMITTING",
		"Intercept order starts in transmission"
	)
	state.advance_frame(6.0, 10.0) # 60s delay
	_check_equal(
		state.get_intercept_order_status(),
		"ACTIVE",
		"Intercept course activates after 60-second order delay"
	)
	_check_equal(
		state.get_presented_aspect_name(),
		"PORT",
		"Oblique broadside closure presents a shielded sidewall"
	)
	_check_near(
		state.get_point_defense_probability(),
		0.35,
		"Oblique broadside closure adds +10% lateral PD evasion bonus"
	)
	var flagship_before: Dictionary = state._simulation.get_entity_state("warspite")
	state.advance_frame(10.0, 10.0) # 100s burn
	var flagship_after: Dictionary = state._simulation.get_entity_state("warspite")
	_check(
		flagship_after["position"][0] > flagship_before["position"][0],
		"Active intercept burn accelerates RANS Warspite toward the enemy cruisers"
	)
	_check(
		state.order_intercept_course(BridgeState.InterceptCourse.FLANK_INTERCEPT),
		"Player can switch intercept course to High-G Direct Intercept"
	)
	state.advance_frame(6.0, 10.0)
	_check_equal(
		state.get_intercept_course_name(),
		"FLANK_INTERCEPT",
		"High-G Direct Intercept activates after 60 seconds"
	)
	_check_equal(
		state.get_presented_aspect_name(),
		"FORE",
		"High-G Direct Intercept exposes the Fore throat during the bow-on burn"
	)


func _run_hyper_out_tests() -> void:
	# 1. Hyper Out is always available (even in Cruise Condition at T+00:00) and contested during ambush
	var contested_state = BridgeState.new(20261213)
	_check(
		contested_state.can_order_intercept_course(BridgeState.InterceptCourse.HYPER_OUT),
		"Hyper Out is always available in Astrogator even at T+00:00 in Cruise Condition"
	)
	_check(contested_state.order_hyper_out(), "Hyper Out order queues cleanly")
	contested_state.advance_frame(6.0, 10.0) # 60s order delay
	_check_equal(
		contested_state.get_intercept_course_name(),
		"HYPER_OUT",
		"Hyper Out activates after 60-second order delay"
	)
	_check_equal(
		contested_state.get_presented_aspect_name(),
		"AFT",
		"Hyper Out exposes the Aft throat while burning away from the system"
	)
	_check(
		contested_state.hyper_out_contested and not contested_state.is_hyper_out_fast_forward_allowed(),
		"Hyper Out stays at player time speed when enemy salvos can still intercept"
	)

	# 2. Clear uncontested escape auto-warps (60x) and finishes within 60 real seconds
	var clear_mission = MissionDataScript.create_mission_01_default(20261213)
	clear_mission.enemy_launch_time_seconds = 99999.0
	clear_mission.flank_salvo_size = 0
	clear_mission.wave_2_salvo_size = 0
	var escape_state = BridgeState.new(20261213, clear_mission)
	escape_state.order_hyper_out()
	escape_state.advance_frame(6.0, 10.0) # 60s order delay
	_check(
		escape_state.is_hyper_out_fast_forward_allowed(),
		"Uncontested Hyper Out enables 60x fast-forward warp"
	)
	var real_seconds_spent: float = 0.0
	while (
		escape_state.mission_outcome == BridgeState.MissionOutcome.IN_PROGRESS
		and real_seconds_spent < 60.0
	):
		escape_state.advance_frame(0.5, BridgeState.HYPER_WARP_TIME_MULTIPLIER)
		real_seconds_spent += 0.5
	_check_equal(
		escape_state.get_mission_outcome_name(),
		"ESCAPED",
		"Reaching the Hyper-Limit resolves mission outcome as ESCAPED"
	)
	_check(
		real_seconds_spent <= 60.0,
		"Uncontested Hyper Out completes within one real minute at 60x warp"
	)


func _run_mission_objectives_and_cruiser_combat_tests() -> void:
	# 1. Warspite broadside range gating & cruiser DESTROYED outcome
	var destroy_state = BridgeState.new(20261213)
	destroy_state.advance_frame(84.0, 10.0) # T+14:00
	destroy_state.toggle_alert_state()
	_check(
		not destroy_state.can_fire_warspite_broadside(),
		"Warspite broadsides cannot fire while enemy cruisers are beyond 7.0 lm"
	)
	destroy_state._simulation._entities["warspite"]["position"] = PackedFloat64Array([2.5 * BridgeState.LIGHT_MINUTE_M, 0.0])
	_check(
		destroy_state.can_fire_warspite_broadside(),
		"Warspite broadsides unlock once closed within 7.0 lm"
	)
	_check(destroy_state.fire_warspite_broadside(), "Warspite fires broadside salvo at cruisers")
	_check_equal(
		destroy_state.warspite_salvos_remaining,
		2,
		"Firing Warspite broadside decrements remaining salvos (3 -> 2)"
	)
	destroy_state.apply_cruiser_damage(200.0)
	_check_equal(
		destroy_state.get_cruiser_group_state_name(),
		"DESTROYED",
		"Lethal cruiser damage sets cruiser state to DESTROYED"
	)

	# 2. Cruiser SURRENDERED outcome when crippled at close range
	var surrender_state = BridgeState.new(20261213)
	surrender_state.set_enemy_commander_personality(BridgeState.EnemyCommanderPersonality.BALANCED)
	surrender_state._simulation._entities["warspite"]["position"] = PackedFloat64Array([6.0 * BridgeState.LIGHT_MINUTE_M, 0.0])
	surrender_state.apply_cruiser_damage(175.0) # 100 SW + 75 hull -> 25% hull at ~2 lm
	_check_equal(
		surrender_state.get_cruiser_group_state_name(),
		"SURRENDERED",
		"Crippled balanced cruisers at close range surrender"
	)

	# 3. Cruiser DISENGAGING -> HYPERED_OUT + Caledon Prime Orbit -> VICTORY
	var clear_mission = MissionDataScript.create_mission_01_default(20261213)
	clear_mission.enemy_launch_time_seconds = 99999.0
	clear_mission.flank_salvo_size = 0
	clear_mission.wave_2_salvo_size = 0
	var orbit_state = BridgeState.new(20261213, clear_mission)
	orbit_state.set_enemy_commander_personality(BridgeState.EnemyCommanderPersonality.BALANCED)
	_check(
		not orbit_state.can_order_caledon_orbit(),
		"Caledon Prime orbit cannot be plotted while enemy cruisers are still active"
	)
	orbit_state.apply_cruiser_damage(150.0) # 100 SW + 50 hull -> 50% hull at 8 lm -> DISENGAGING
	_check_equal(
		orbit_state.get_cruiser_group_state_name(),
		"DISENGAGING",
		"Heavily damaged cruisers at long range begin disengaging to hyper out"
	)
	orbit_state.advance_frame(18.5, 10.0) # 185s > 180s disengage burn
	_check_equal(
		orbit_state.get_cruiser_group_state_name(),
		"HYPERED_OUT",
		"Disengaging cruisers hyper out after disengagement burn"
	)
	_check(
		orbit_state.can_order_caledon_orbit(),
		"Caledon Prime orbit unlocks once enemy cruisers are neutralized and space is clear"
	)
	_check(orbit_state.order_caledon_orbit(), "Plot Orbit: Caledon Prime order queues cleanly")
	orbit_state.advance_frame(6.0, 10.0) # 60s order delay
	_check(
		orbit_state.is_auto_warp_allowed(),
		"Clear transit to Caledon Prime orbit enables 60x auto-warp"
	)
	var real_sec: float = 0.0
	while (
		orbit_state.mission_outcome == BridgeState.MissionOutcome.IN_PROGRESS
		and real_sec < 60.0
	):
		orbit_state.advance_frame(0.5, orbit_state.get_effective_time_multiplier(1.0))
		real_sec += 0.5
	_check(
		orbit_state.caledon_orbit_achieved,
		"Task Group 14.2 reaches Caledon Prime orbit"
	)
	_check_equal(
		orbit_state.get_mission_outcome_name(),
		"VICTORY",
		"Neutralizing enemy cruisers and reaching Caledon Prime orbit achieves Mission 01 VICTORY"
	)

	# 4. Enemy commander morale personality variance (CAUTIOUS vs FANATICAL + seeded variety)
	var cautious = BridgeState.new(101)
	cautious.set_enemy_commander_personality(BridgeState.EnemyCommanderPersonality.CAUTIOUS)
	cautious.apply_cruiser_damage(135.0) # 100 SW + 35 hull -> 65% hull
	_check_equal(
		cautious.get_cruiser_group_state_name(),
		"DISENGAGING",
		"Cautious raider commander disengages early at 65% hull"
	)

	var fanatical = BridgeState.new(102)
	fanatical.set_enemy_commander_personality(BridgeState.EnemyCommanderPersonality.FANATICAL)
	fanatical.apply_cruiser_damage(160.0) # 100 SW + 60 hull -> 40% hull
	_check_equal(
		fanatical.get_cruiser_group_state_name(),
		"ACTIVE",
		"Fanatical commander keeps fighting at 40% hull"
	)

	var seen_personalities: Dictionary = {}
	for seed_val in range(1, 30):
		var p_state = BridgeState.new(seed_val)
		seen_personalities[p_state.get_enemy_commander_personality_name()] = true
	_check(
		seen_personalities.size() == 3,
		"Different mission seeds produce all three enemy commander personalities"
	)

	# 5. Hailing unidentified contacts via Flag Comms (two-way light-speed delay + taunting reply)
	var hail_state = BridgeState.new(20261213)
	hail_state.advance_frame(48.0, 10.0) # T+08:00 destroyers visible, still in Cruise Condition
	_check(
		hail_state.hail_contact("destroyers"),
		"Flag Comms can hail unidentified destroyers even in Cruise Condition"
	)
	_check_equal(
		hail_state.get_hail_summary()["state"],
		"IN_TRANSIT",
		"Hail enters IN_TRANSIT for two-way light-speed round trip"
	)
	hail_state.advance_frame(23.9, 10.0) # 239s < 240s RTT
	_check_equal(
		hail_state.get_hail_summary()["state"],
		"IN_TRANSIT",
		"Hail reply does not arrive before two-way light-speed delay (04:00)"
	)
	hail_state.advance_frame(0.1, 10.0) # 240s RTT complete
	var hail_reply: Dictionary = hail_state.get_hail_summary()
	_check(
		hail_reply["state"] == "RESPONSE_RECEIVED" or hail_reply["state"] == "NO_RESPONSE",
		"Unidentified destroyers resolve hail after two-way light-speed delay"
	)
	_check(
		hail_reply["unread"],
		"Completed hail flags unread comms badge"
	)

	var saw_taunt: bool = hail_reply["state"] == "RESPONSE_RECEIVED"
	var saw_silence: bool = hail_reply["state"] == "NO_RESPONSE"
	for h_seed in range(1, 25):
		var hs = BridgeState.new(h_seed)
		hs.advance_frame(48.0, 10.0)
		hs.hail_contact("destroyers")
		hs.advance_frame(24.0, 10.0)
		var res: Dictionary = hs.get_hail_summary()
		if res["state"] == "RESPONSE_RECEIVED" and res["response_text"].contains("NO TRANSPONDER"):
			saw_taunt = true
		elif res["state"] == "NO_RESPONSE" and res["response_text"].contains("RADIO SILENCE"):
			saw_silence = true
		if saw_taunt and saw_silence:
			break
	_check(saw_taunt, "Hailing active raiders can produce a taunting reply without revealing origin")
	_check(saw_silence, "Hailing active raiders can receive complete radio silence (no answer)")


func _run_engineering_tests() -> void:
	var eng = BridgeState.new(20261213)
	_check(
		not eng.can_order_sidewall_boost(),
		"Sidewall Capacitor Boost requires Battle Stations and a damaged sidewall"
	)
	_check(
		not eng.can_toggle_reactor_overdrive(),
		"Reactor Overdrive requires Battle Stations"
	)
	eng.toggle_alert_state()
	eng.warspite_port_sidewall_hp = 50.0
	eng.presented_aspect = BridgeState.PresentedAspect.PORT
	_check(eng.order_sidewall_boost(), "Sidewall Capacitor Boost activates on damaged sidewall under Battle Stations")
	_check(eng.warspite_reactor_heat >= 25.0, "Sidewall boost adds reactor heat")
	eng.advance_frame(30.0, 1.0)
	_check(eng.warspite_port_sidewall_hp >= 85.0, "Sidewall boost recharges presented sidewall over 30s")
	_check(not eng.can_order_sidewall_boost(), "Sidewall boost enforces 90s capacitor cooldown")

	eng.warspite_hull_hp = 60.0
	_check(eng.toggle_damage_control(), "Damage Control Teams deploy when hull < 85%")
	eng.advance_frame(80.0, 1.0)
	_check(eng.warspite_hull_hp >= 84.9 and not eng.damage_control_active, "Damage Control patches hull up to 85% and stands down")

	_check(eng.toggle_reactor_overdrive(), "Reactor Overdrive engages under Battle Stations")
	eng.advance_frame(260.0, 1.0)
	_check(eng.reactor_overheated_tripped and not eng.reactor_overdrive_active, "Reactor Overdrive trips thermal interlock at 95% heat")


func _run_combat_intensity_tests() -> void:
	var st = BridgeState.new(20261213)
	# 1. EW Decoy Drone adds +25% PD probability for 45s
	var base_pd: float = st.get_point_defense_probability()
	_check(st.deploy_ew_decoy(), "EW Decoy Drone deploys cleanly")
	_check_equal(st.ew_decoy_charges, 1, "EW Decoy Drone decrements remaining charges")
	_check_near(st.get_point_defense_probability(), base_pd + 0.25, "Active EW Decoy Drone boosts PD by +25%")
	st.advance_frame(50.0, 1.0)
	_check_near(st.get_point_defense_probability(), base_pd, "EW Decoy Drone PD bonus expires after 45s")

	# 2. Subsystem Damage & DC Priority Repair + Crew Stress & XO Composure
	st.apply_missile_impact_damage(35.0)
	_check(st.crew_stress >= 20.0, "Hull breach raises bridge crew stress")
	_check(
		st.subsys_reactor_hp < 100.0 or st.subsys_fire_control_hp < 100.0,
		"Hull breach damages either main reactor or fire-control subsystem"
	)
	var damaged_key: String = "reactor" if st.subsys_reactor_hp < 100.0 else "fire_control"
	st.set_dc_priority(damaged_key)
	_check(st.toggle_damage_control(), "Damage Control activates to repair damaged subsystem")
	st.advance_frame(30.0, 1.0)
	_check(
		st.subsys_reactor_hp >= 99.9 and st.subsys_fire_control_hp >= 99.9,
		"Priority Damage Control restores damaged subsystem back to 100%"
	)
	st.crew_stress = 40.0
	var stressed_delay: float = st.get_effective_order_resolution_seconds()
	_check(stressed_delay > st.mission_data.order_resolution_seconds, "Crew stress slows order resolution time")
	_check(st.order_crew_composure(), "XO Rally steadies bridge crew when stress >= 15%")
	_check(st.crew_stress < 10.0, "XO Rally reduces crew stress immediately")

	# 3. CIC Event Log
	st.add_cic_log("TACTICAL", "Test CIC log entry")
	_check_equal(st.cic_log.size(), 1, "CIC Event Log records timestamped entries")


func _run_campaign_state_tests() -> void:
	var CampaignScript = preload("res://scripts/campaign_state.gd")
	var SectorScript = preload("res://scripts/resources/sector_map_data.gd")

	var camp = CampaignScript.new()
	camp.save_enabled = false
	_check_equal(camp.active_mission_id, "mission_01", "Campaign starts on Mission 01")

	# Branch A: Mission 01 Victory WITH intel -> unlocks Mission 02A (Operation Starfall) + RANS EW modifier
	camp.record_mission_01_result("VICTORY", true, 900.0)
	_check_equal(camp.active_mission_id, "mission_02a", "Intel victory unlocks Mission 02A (Operation Starfall)")
	_check(camp.is_mission_unlocked("mission_02a") and camp.is_mission_unlocked("mission_02b"), "Intel victory unlocks Branch A (02A) as active while Branch B (02B) stays replayable")
	_check_equal(camp.get_active_mission_system_id(), "tarsis_reach", "Active mission system shifts to Tarsis Reach")
	var sec = SectorScript.create_default_sector()
	camp.apply_modifiers_to_factions(sec.factions)
	_check_equal(sec.factions["RANS"].get_stat_modifier("sensor_ew"), 1, "Intel victory applies +1 RANS Sensor/EW story modifier")

	# Serialization round-trip
	var snap: Dictionary = camp.to_dict()
	var camp2 = CampaignScript.new()
	camp2.save_enabled = false
	camp2.from_dict(snap)
	_check_equal(camp2.active_mission_id, "mission_02a", "Campaign save/load preserves active branch")
	_check(camp2.m01_intel_captured, "Campaign save/load preserves intel_captured flag")

	# Branch B: Mission 01 Victory WITHOUT intel -> unlocks Mission 02B (Ghost Trail) in New Geneva
	camp.record_mission_01_result("VICTORY", false, 920.0)
	_check_equal(camp.active_mission_id, "mission_02b", "No-intel victory unlocks Mission 02B (Ghost Trail)")
	_check_equal(camp.get_active_mission_system_id(), "new_geneva", "Active mission system shifts to New Geneva")
	camp.free()
	camp2.free()

	# Faction-asymmetric MissileData & ShipData catalogs
	var MissileScript = preload("res://scripts/resources/missile_data.gd")
	var ShipScript = preload("res://scripts/resources/ship_data.gd")
	var m_cat: Dictionary = MissileScript.create_catalog()
	var s_cat: Dictionary = ShipScript.create_catalog()
	_check(m_cat["rans_starlance"].max_range_lm > m_cat["vhn_iron_pike"].max_range_lm, "Republic Starlance out-ranges Vaelor Iron Pike")
	_check(m_cat["ksdf_hayabusa"].max_range_lm > m_cat["rans_starlance"].max_range_lm, "Kagura Hayabusa-9 out-ranges Republic Starlance")
	# GDD §missile table: Starlance 58 warhead vs Iron Pike 42
	_check(m_cat["rans_starlance"].warhead_damage > m_cat["vhn_iron_pike"].warhead_damage, "Republic Starlance carries a heavier warhead than Vaelor Iron Pike (GDD table)")
	_check(s_cat["vhn_raider_bc"].armor_rating > s_cat["rans_warspite_cl"].armor_rating, "Vaelor Battlecruiser has thicker armor than Warspite")
	_check(s_cat["rans_spectre_ff"].max_acceleration_g > s_cat["rans_warspite_cl"].max_acceleration_g, "Spectre scout frigate accelerates faster than Warspite")
	_check_equal(s_cat["rans_warspite_cl"].get_broadside_salvos_capacity(), 6, "Warspite 36-missile magazine / 6 tubes yields 6 full broadsides")


func _run_operation_starfall_tests() -> void:
	var CampaignScript = preload("res://scripts/campaign_state.gd")
	var m02a = MissionDataScript.create_mission_02a_starfall(20261221)
	var st = BridgeState.new(20261221, m02a)

	# 1. Tarsis Reach system, Spectre + Warspite pod reinforcements, unshielded Anvil Station
	_check(st.is_operation_starfall(), "Mission 02A reports is_operation_starfall() = true")
	_check_equal(st.star_system_data.system_name, "Tarsis Reach", "Operation Starfall loads Tarsis Reach system atlas")
	_check_near(st.star_system_data.hyper_limit_lm, 15.2, "Tarsis Reach hyper-limit is 15.2 lm")
	_check_equal(st.ew_decoy_charges, 3, "RANS Spectre provides 3 Ghost Decoy Drone charges")
	_check_equal(st.warspite_salvos_remaining, 5, "Warspite external pod rack provides 5 total broadside/pod salvos")
	_check_near(st.cruiser_group_hull_hp, 120.0, "Anvil Station starts at 120 hull HP")
	_check_near(st.cruiser_group_sidewall_hp, 0.0, "Anvil Station starts unshielded while Hammerfall is cold")
	_check(not st.tarsis_alarm_triggered, "TG 14.2 enters Tarsis Reach under EMCON stealth")
	_check_equal(st.get_available_contact_ids(), ["cruisers"], "Anvil Station is immediately targetable at T+00:00 without duplicate ghost")
	_check(st.can_order_intercept_course(BridgeState.InterceptCourse.BROADSIDE_CLOSURE), "Stealth approach course to Anvil Station is plottable under Cruise/EMCON at T+00:00")

	# 2. Passive EMCON holds enemy waves; Spectre Ghost Decoy Drone completely fools pickets during stealth approach
	st.advance_frame(60.0, 10.0) # T+10:00
	_check(not st.tarsis_alarm_triggered, "Passive EMCON keeps Tarsis Alarm silent before picket sweep")
	_check(st.deploy_ew_decoy(), "RANS Spectre deploys Ghost Decoy Drone")
	st.advance_frame(120.0, 10.0) # T+30:00 (well past T+18:00 picket sweep!)
	_check(st.picket_spoofed_by_decoy, "Spectre Ghost Decoy Drone spoofs VHN Picket Destroyers")
	_check(not st.tarsis_alarm_triggered, "Spoofed pickets stay fooled throughout passive stealth approach")

	# 3. Switching to Active Radar trips Tarsis Alarm -> Hammerfall cold-start -> undocks after 6:00
	st.toggle_alert_state()
	_check(st.request_sensor_mode(BridgeState.SensorMode.ACTIVE), "Active Radar order queues")
	st.advance_frame(7.0, 10.0) # 70s -> Active Radar online
	_check(st.tarsis_alarm_triggered, "Active Radar trips Tarsis Alarm immediately")
	_check(not st.hammerfall_undocked, "VHN Hammerfall still spooling up cold reactors immediately after alarm")
	st.advance_frame(37.0, 10.0) # +370s (> 360s spool-up)
	_check(st.hammerfall_undocked, "VHN Hammerfall undocks after 6-minute cold-start spool-up")
	_check(st.cruiser_group_sidewall_hp > 0.0, "Undocked Hammerfall interposes sidewalls over Anvil Station")

	# 4. Anvil Station never disengages or hypers out when damaged; destroying it + Hyper Out = VICTORY
	st.cruiser_group_hull_hp = 25.0
	st._evaluate_cruiser_morale()
	_check_equal(st.get_cruiser_group_state_name(), "ACTIVE", "Damaged Anvil Station stays ACTIVE and never disengages or hypers out")
	st.cruiser_group_hull_hp = 0.0
	st._evaluate_cruiser_morale()
	st.advance_frame(1.0, 1.0)
	_check(st.anvil_station_destroyed, "Destroying orbital depot sets anvil_station_destroyed = true")
	_check_equal(st.get_mission_outcome_name(), "IN_PROGRESS", "Mission remains active until Task Group 14.2 extracts via Hyper Out")
	_check(not st.can_order_caledon_orbit(), "Caledon orbit button is disabled in Operation Starfall")
	# Verify no stale-timestamp instant-impact enemy salvos killed Warspite during stealth raid past T+30:00
	_check_near(st.warspite_hull_hp, 100.0, "No stale-timestamp instant-impact enemy missiles damaged Warspite after T+30:00 alarm")
	# Simulate clean extraction after intercepting threats (clear pending inbound salvos)
	for em in st._enemy_missiles:
		em["state"] = BridgeState.EnemyMissileState.INTERCEPTED
	st._relief_salvo_launched = true
	_check(st.order_hyper_out(), "Hyper Out extraction order queues cleanly")
	st.advance_frame(6.0, 10.0)
	var steps: int = 0
	while st.mission_outcome == BridgeState.MissionOutcome.IN_PROGRESS and steps < 120:
		st.advance_frame(0.5, BridgeState.HYPER_WARP_TIME_MULTIPLIER)
		steps += 1
	_check_equal(st.get_mission_outcome_name(), "VICTORY", "Hyper Out after destroying Anvil Station resolves as DECISIVE VICTORY")

	# 5. CampaignState applies -2 VHN Industry & -1 VHN Economy on Operation Starfall victory
	var camp = CampaignScript.new()
	camp.save_enabled = false
	camp.record_mission_01_result("VICTORY", true, 900.0) # Main-branch path into 02A
	camp.record_mission_02a_result("VICTORY", true, true, 1200.0)
	_check_equal(int(camp.faction_modifiers.get("VHN", {}).get("industry", 0)), -2, "Operation Starfall victory inflicts -2 VHN Industrial Capacity")
	_check_equal(int(camp.faction_modifiers.get("VHN", {}).get("economy", 0)), -1, "Operation Starfall victory inflicts -1 VHN Economic Output")
	camp.free()


func _run_ghost_trail_tests() -> void:
	var CampaignScript = preload("res://scripts/campaign_state.gd")
	var m02b = MissionDataScript.create_mission_02b_ghost_trail(20261222)
	var st = BridgeState.new(20261222, m02b)

	# 1. New Geneva atlas + 3 merchant convoys visible; ROE blocks firing before unmasking
	_check(st.is_ghost_trail(), "Mission 02B reports is_ghost_trail() = true")
	_check_equal(st.star_system_data.system_name, "New Geneva", "Ghost Trail loads New Geneva system atlas")
	_check_near(st.star_system_data.hyper_limit_lm, 10.1, "New Geneva hyper-limit is 10.1 lm")
	_check_equal(st.get_available_contact_ids(), ["convoy_alpha", "convoy_beta", "cruisers"], "All 3 merchant convoys are visible at T+00:00 while Shadow Fang lurks hidden")
	st.toggle_alert_state()
	_check(not st.can_fire_warspite_broadside(), "Strict ROE prevents firing on unverified Convoy Gamma before transponder scan")

	# 2. Moving convoys start outside 4.0 lm scan range; closing within 4.0 lm lets Spectre verify Alpha/Beta and unmask Gamma
	_check(not st.can_scan_transponder("cruisers"), "Convoys start beyond 4.0 lm scanner range — requires real approach maneuver")
	st._simulation._entities["warspite"]["position"] = PackedFloat64Array([3.6 * BridgeState.LIGHT_MINUTE_M, 0.2 * BridgeState.LIGHT_MINUTE_M])
	_check(st.can_scan_transponder("convoy_alpha"), "Convoy Alpha is scannable once closed within 4.0 lm")
	_check(not st.scan_transponder("convoy_alpha").is_empty(), "Scanning Convoy Alpha verifies Talos Bulk Ore Haulers")
	_check(st.convoy_alpha_scanned, "convoy_alpha_scanned flips true")
	_check(not st.scan_transponder("convoy_beta").is_empty(), "Scanning Convoy Beta verifies neutral Kagura KSDF convoy")
	_check(st.convoy_beta_scanned, "convoy_beta_scanned flips true")
	_check(not st.scan_transponder("cruisers").is_empty(), "Scanning Convoy Gamma unmasks the Vaelor Q-Ship!")
	_check(st.gamma_unmasked, "gamma_unmasked flips true on transponder interrogation")
	_check(st._gt_qship_salvo_launched, "Unmasked Q-Ship immediately fires surprise 4-missile salvo")
	_check(st.can_fire_warspite_broadside(), "Weapons unlock against unmasked VHN Q-Ship")

	# 3. 90s after unmasking, VHN Shadow Fang ambush springs from Hades-2 moon shadow
	st.advance_frame(10.0, 10.0) # +100s
	_check(st.shadow_fang_ambush_sprung, "VHN Shadow Fang ambush springs 90 seconds after Convoy Gamma is unmasked")
	_check(st.get_available_contact_ids().has("destroyers"), "Shadow Fang ambush wing appears in contacts")
	_check(st.can_fire_offensive_salvo(), "Ambush destroyers are immediately targetable once ambush springs")

	# 4. Crippling Convoy Gamma (<=35% hull) triggers surrender -> Marine boarding captures nav-core -> DECISIVE VICTORY
	st.cruiser_group_hull_hp = 30.0
	st._evaluate_cruiser_morale()
	_check_equal(st.get_cruiser_group_state_name(), "SURRENDERED", "Crippled Q-Ship cuts drives and surrenders for boarding")
	st.advance_frame(1.0, 1.0)
	_check(st.dispatch_marine_boarding(), "RANS Talon-1 launches to board crippled Q-Ship")
	for em in st._enemy_missiles:
		em["state"] = BridgeState.EnemyMissileState.INTERCEPTED
	st.forward_wing_defeated = true
	st.advance_frame(12.0, 10.0) # +120s (>110s boarding completion)
	_check(st.gamma_boarded and st.intel_captured, "Boarding completes and extracts Vaelor nav-core")
	_check_equal(st.get_mission_outcome_name(), "VICTORY", "Boarding Convoy Gamma resolves Mission 02B as DECISIVE VICTORY")

	# 5. CampaignState unlocks reinforced Operation Starfall (+1 VHN Political Will)
	var camp = CampaignScript.new()
	camp.save_enabled = false
	camp.record_mission_01_result("VICTORY", false, 900.0) # Main-branch path into 02B
	camp.record_mission_02b_result("VICTORY", true, false, 600.0)
	_check(camp.vaelor_unmasked and camp.is_mission_unlocked("mission_02a"), "Ghost Trail victory unmasks Vaelor and unlocks Operation Starfall")
	_check_equal(int(camp.faction_modifiers.get("VHN", {}).get("political_will", 0)), 1, "Ghost Trail re-merge grants Vaelor +1 Political Will")
	camp.free()


func _check_equal(actual: Variant, expected: Variant, description: String) -> void:
	_check(actual == expected, "%s (expected %s, got %s)" % [description, expected, actual])
