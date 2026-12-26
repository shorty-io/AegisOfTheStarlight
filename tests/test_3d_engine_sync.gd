extends SceneTree

const MissionScenarioRef = preload("res://scripts/combat/mission_scenario.gd")
const CombatBridgeControllerRef = preload("res://scripts/combat/combat_bridge_controller.gd")
const CombatUnitRef = preload("res://scripts/combat/combat_unit.gd")
const CinematicWindowScript = preload("res://scripts/cinematic_action_window.gd")

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	_run_tests()
	print("PHASE_D_3D_SYNC_TESTS: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] " + msg)
	else:
		_failed += 1
		printerr("  [FAIL] " + msg)


func _run_tests() -> void:
	var cam = CinematicWindowScript.new()
	cam._scene_root = Node3D.new()
	cam._fx_container = Node3D.new()
	cam._scene_root.add_child(cam._fx_container)

	# 1. Mission 01: 7 ships, NO Spectre!
	var m01 = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_01(), 101)
	cam.bind_combat_engine(m01.engine)
	_check(cam._engine_unit_nodes.size() == 7, "M01 dynamically spawned all 7 3D ship nodes")
	_check(not cam._engine_unit_nodes.has("spectre"), "M01 has NO Spectre 3D node")

	# 2. Mission 02A: dynamically replaces M01 with 8 units including Spectre & Anvil Station
	var m02a = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_02a(), 202)
	cam.bind_combat_engine(m02a.engine)
	_check(cam._engine_unit_nodes.size() == 8, "M02A dynamically spawned all 8 3D nodes")
	_check(cam._engine_unit_nodes.has("spectre") and cam._engine_unit_nodes.has("anvil_station"), "M02A includes Spectre and Anvil Station 3D nodes")

	# 3. Mission 02B: 10 units, hidden ambushers start invisible, destruction hides 3D node automatically
	var m02b = CombatBridgeControllerRef.from_scenario(MissionScenarioRef.create_mission_02b(), 303)
	cam.bind_combat_engine(m02b.engine)
	_check(cam._engine_unit_nodes.size() == 10, "M02B dynamically spawned all 10 3D nodes")
	_check(not cam._engine_unit_nodes["shadow_fang"]["root"].visible, "Hidden Shadow Fang starts invisible in 3D")
	_check(cam._engine_unit_nodes["spectre"]["root"].visible, "Alive Spectre starts visible in 3D")

	# Destroy Spectre -> automatic 3D removal on sync
	var sp = m02b.engine.get_unit("spectre")
	sp.status = CombatUnitRef.Status.DESTROYED
	cam._sync_engine_3d_fleet(0.1)
	_check(not cam._engine_unit_nodes["spectre"]["root"].visible, "Destroyed Spectre automatically hidden in 3D")

	# Reveal ambush wing -> Shadow Fang & Ambush DD-1 become visible in 3D
	m02b.engine.trigger_alert("VHN", "Test reveal")
	m02b.step(1.0, 1.0)
	cam._sync_engine_3d_fleet(0.1)
	_check(cam._engine_unit_nodes["shadow_fang"]["root"].visible and cam._engine_unit_nodes["ambush_dd_1"]["root"].visible, "Revealed ambush ships automatically visible in 3D")

	# Solo STRIKE_IMPACT on ambush_dd_1 isolates ONLY ambush_dd_1
	cam.consume_combat_cues([{"cue": "STRIKE_IMPACT", "target_id": "ambush_dd_1", "target_friendly": false}])
	cam._sync_engine_3d_fleet(0.1)
	_check(cam._engine_focus_unit_id == "ambush_dd_1", "3D camera focused specifically on ambush_dd_1")
	_check(cam._engine_unit_nodes["ambush_dd_1"]["root"].visible and not cam._engine_unit_nodes["ambush_dd_2"]["root"].visible, "Solo impact cut isolated ONLY ambush_dd_1 (hid sibling DD-2)")

	cam._scene_root.free()
	cam.free()
	var ShipMeshBuilderRef = preload("res://scripts/ship_mesh_builder.gd")
	ShipMeshBuilderRef.clear_caches()
