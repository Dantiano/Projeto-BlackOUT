extends SceneTree
## Phase 02 structural and runtime smoke tests. Run with:
## godot --headless --path . --script res://tests/phase_02_runner.gd

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _assert(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("[PASS] ", label)
	else:
		_failed += 1
		_failures.append(label)
		print("[FAIL] ", label)


func _run() -> void:
	print("PROJECT BLACKOUT — PHASE 02 TESTS")
	var packed: PackedScene = load("res://scenes/player/player_test.tscn") as PackedScene
	_assert(packed != null, "Player test arena loads")
	if packed == null:
		_finish()
		return

	var arena: Node3D = packed.instantiate() as Node3D
	root.add_child(arena)
	await process_frame
	await physics_frame

	var player: CharacterBody3D = arena.get_node_or_null(^"Player") as CharacterBody3D
	_assert(player != null, "Player instance is a CharacterBody3D")
	if player == null:
		_finish()
		return

	var camera_pivot: Node3D = player.get_node_or_null(^"CameraPivot") as Node3D
	var camera: Camera3D = player.get_node_or_null(^"CameraPivot/Camera3D") as Camera3D
	var movement: Node = player.get_node_or_null(^"MovementController")
	_assert(camera_pivot != null and camera != null and camera.current, "Player camera is active and correctly nested")
	_assert(movement != null, "MovementController component is mounted")
	_assert(player.get_node_or_null(^"CollisionShape3D") is CollisionShape3D, "Player collision shape exists")

	if movement != null:
		_assert(is_equal_approx(float(movement.get("walk_speed")), 5.2), "Default walk speed is 5.2 m/s")
		_assert(is_equal_approx(float(movement.get("sprint_speed")), 8.0), "Default sprint speed is 8.0 m/s")
		_assert(is_equal_approx(float(movement.get("crouch_speed")), 2.8), "Default crouch speed is 2.8 m/s")
		_assert(is_equal_approx(float(movement.call("get_target_speed")), 5.2), "Neutral input selects walk speed")
		InputRouter.set_virtual_action(&"sprint", true)
		_assert(is_equal_approx(float(movement.call("get_target_speed")), 8.0), "Sprint action selects sprint speed")
		InputRouter.set_virtual_action(&"sprint", false)
		InputRouter.set_virtual_action(&"crouch", true)
		_assert(is_equal_approx(float(movement.call("get_target_speed")), 2.8), "Crouch action overrides sprint speed")
		InputRouter.set_virtual_action(&"crouch", false)

		# Exercise real CharacterBody3D movement against the test floor.
		var start_z: float = player.global_position.z
		InputRouter.set_virtual_action(&"move_forward", true)
		for frame: int in range(30):
			await physics_frame
		InputRouter.set_virtual_action(&"move_forward", false)
		_assert(player.global_position.z < start_z - 0.25, "Forward input moves the player through physics")

		# Crouch must physically shorten the capsule while held.
		InputRouter.set_virtual_action(&"crouch", true)
		for frame: int in range(20):
			await physics_frame
		var collision: CollisionShape3D = player.get_node(^"CollisionShape3D") as CollisionShape3D
		var capsule: CapsuleShape3D = collision.shape as CapsuleShape3D
		_assert(capsule.height < 1.8, "Crouch reduces the physical capsule height")
		InputRouter.set_virtual_action(&"crouch", false)

	if camera_pivot != null:
		camera_pivot.call("set_pitch_degrees", 120.0)
		_assert(is_equal_approx(float(camera_pivot.get("pitch_degrees")), 85.0), "Camera pitch clamps at upper limit")
		camera_pivot.call("set_pitch_degrees", -120.0)
		_assert(is_equal_approx(float(camera_pivot.get("pitch_degrees")), -85.0), "Camera pitch clamps at lower limit")

	var touch: Node = arena.get_node_or_null(^"TouchControls")
	_assert(touch != null, "TouchControls overlay is mounted in test arena")
	InputRouter.release_all_virtual_actions()
	arena.queue_free()
	await process_frame
	_finish()


func _finish() -> void:
	print("PHASE 02 SUMMARY: PASSED=%d | FAILED=%d" % [_passed, _failed])
	if not _failures.is_empty():
		for failure: String in _failures:
			print("[FAILURE] ", failure)
	quit(1 if _failed > 0 else 0)
