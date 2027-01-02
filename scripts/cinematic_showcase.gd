extends Control

const Mission01BridgeState = preload("res://scripts/mission_01_bridge_state.gd")
const CinematicActionWindow = preload("res://scripts/cinematic_action_window.gd")

var _state
var _cam_window


func _ready() -> void:
	get_viewport().gui_embed_subwindows = false
	_state = Mission01BridgeState.new()
	_build_ui()

	_cam_window = CinematicActionWindow.new()
	_cam_window.close_requested.connect(func() -> void: _cam_window.visible = false)
	add_child(_cam_window)
	_cam_window.set_mission_state(_state)
	if DisplayServer.get_name().to_lower() != "headless":
		_cam_window.show()
		_cam_window.grab_focus()
	_cam_window.trigger_showcase_scene(CinematicActionWindow.DirectorScene.STRIKE_IMPACT, false, true)


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.04, 0.06, 0.10, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var title_lbl: Label = Label.new()
	title_lbl.text = "AEGIS OF THE STARLIGHT — 3D CINEMATIC SHOWCASE"
	title_lbl.add_theme_font_size_override("font_size", 20)
	title_lbl.add_theme_color_override("font_color", Color(0.42, 0.94, 0.88))
	vbox.add_child(title_lbl)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "Click any button below (or press 1-9, 0, -, =, SPACE, C inside the 3D window) to trigger live combat cutscenes immediately."
	sub_lbl.add_theme_font_size_override("font_size", 13)
	sub_lbl.add_theme_color_override("font_color", Color(0.72, 0.82, 0.92))
	vbox.add_child(sub_lbl)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(grid)

	var buttons: Array[Dictionary] = [
		{"label": "1 · Task Force Cruise", "scene": CinematicActionWindow.DirectorScene.TASK_FORCE_CRUISE, "energy": false, "cruisers": true},
		{"label": "2 · Escort Screen Maneuver", "scene": CinematicActionWindow.DirectorScene.SCREEN_MANEUVER, "energy": false, "cruisers": true},
		{"label": "3 · Main Engine Ignition", "scene": CinematicActionWindow.DirectorScene.ENGINE_IGNITION, "energy": false, "cruisers": true},
		{"label": "4 · Warspite Broadside Launch", "scene": CinematicActionWindow.DirectorScene.STRIKE_LAUNCH, "energy": false, "cruisers": true},
		{"label": "5 · Raider Cruisers Under Fire (PD + Hits)", "scene": CinematicActionWindow.DirectorScene.STRIKE_IMPACT, "energy": false, "cruisers": true},
		{"label": "Raider Destroyers Under Fire (PD + Hits)", "scene": CinematicActionWindow.DirectorScene.STRIKE_IMPACT, "energy": false, "cruisers": false},
		{"label": "6 · Raider Cruiser Salvo Launch", "scene": CinematicActionWindow.DirectorScene.CRUISER_LAUNCH, "energy": false, "cruisers": true},
		{"label": "7 · Spitfire Counter-Missile Launch", "scene": CinematicActionWindow.DirectorScene.CM_LAUNCH, "energy": false, "cruisers": true},
		{"label": "8 · Mid-Space CM Intercept (Spitfire)", "scene": CinematicActionWindow.DirectorScene.CM_INTERCEPT, "energy": false, "cruisers": true},
		{"label": "Hegemony CM Intercept (Talon Cluster)", "scene": CinematicActionWindow.DirectorScene.CM_INTERCEPT, "energy": false, "cruisers": false},
		{"label": "9 · Friendly PD Railgun Kills", "scene": CinematicActionWindow.DirectorScene.PD_ENGAGEMENT, "energy": false, "cruisers": true},
		{"label": "0 · Close-Range Laser/Graser Duel", "scene": CinematicActionWindow.DirectorScene.STRIKE_IMPACT, "energy": true, "cruisers": true},
		{"label": "Missiles In Flight Chase", "scene": CinematicActionWindow.DirectorScene.MISSILES_IN_FLIGHT, "energy": false, "cruisers": true},
		{"label": "O · Caledon Prime Orbital Approach", "scene": CinematicActionWindow.DirectorScene.ORBITAL_APPROACH, "energy": false, "cruisers": true},
		{"label": "M · Marine Boarding & Airlock Dock", "scene": CinematicActionWindow.DirectorScene.MARINE_BOARDING, "energy": false, "cruisers": true},
		{"label": "B · Capital Wall-of-Battle (Tempest vs Tyrant)", "scene": CinematicActionWindow.DirectorScene.CAPITAL_SHOWCASE, "energy": false, "cruisers": true},
		{"label": "L · VHN Dominion LHA & Assault Landers", "scene": CinematicActionWindow.DirectorScene.AMPHIBIOUS_SHOWCASE, "energy": false, "cruisers": true},
		{"label": "P · Alcyone Marines (Centurion LHA, Dropships & Kestrel LACs)", "scene": CinematicActionWindow.DirectorScene.REPUBLIC_MARINE_SHOWCASE, "energy": false, "cruisers": true},
		{"label": "D · RANS Dauntless (BC-22) & Mirage EW Broadside", "scene": CinematicActionWindow.DirectorScene.DAUNTLESS_SHOWCASE, "energy": false, "cruisers": true}
	]

	for spec in buttons:
		var btn: Button = Button.new()
		btn.text = spec["label"]
		btn.custom_minimum_size = Vector2(240, 42)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var s_id: int = spec["scene"]
		var is_e: bool = spec["energy"]
		var is_c: bool = spec["cruisers"]
		btn.pressed.connect(func() -> void:
			if is_instance_valid(_cam_window):
				_cam_window.show()
				_cam_window.trigger_showcase_scene(s_id, is_e, is_c)
				_cam_window.grab_focus()
		)
		grid.add_child(btn)

	var util_row: HBoxContainer = HBoxContainer.new()
	util_row.add_theme_constant_override("separation", 12)
	vbox.add_child(util_row)

	var next_ang: Button = Button.new()
	next_ang.text = "NEXT CAMERA ANGLE (C)"
	next_ang.custom_minimum_size = Vector2(220, 40)
	next_ang.pressed.connect(func() -> void:
		if is_instance_valid(_cam_window):
			_cam_window._cycle_shot_angle()
	)
	util_row.add_child(next_ang)

	var show_win: Button = Button.new()
	show_win.text = "BRING 3D WINDOW TO FRONT"
	show_win.custom_minimum_size = Vector2(220, 40)
	show_win.pressed.connect(func() -> void:
		if is_instance_valid(_cam_window):
			_cam_window.show()
			_cam_window.grab_focus()
	)
	util_row.add_child(show_win)
