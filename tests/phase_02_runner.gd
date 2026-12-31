extends SceneTree
## Phase 02 structural, physics, camera, and multi-touch runtime test suite.
## Execute with:
##   godot --headless --path . --script res://tests/phase_02_runner.gd

var _passed: int = 0
var _failed: int = 0
var _not_run: int = 0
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


func _mark_not_run(label: String, reason: String) -> void:
	_not_run += 1
	print("[NOT_RUN] %s — %s" % [label, reason])


func _run() -> void:
	print("==========================================================")
	print(" PROJECT BLACKOUT — PHASE 02 FPS CONTROLLER TEST SUITE")
	print(" Godot: ", Engine.get_version_info().string)
	print("==========================================================")

	var input_router: Node = root.get_node_or_null(^"InputRouter")
	var settings_manager: Node = root.get_node_or_null(^"SettingsManager")
	_assert(input_router != null, "Autoload InputRouter mounted")
	_assert(settings_manager != null, "Autoload SettingsManager mounted")
	if input_router == null or settings_manager == null:
		_finish()
		return

	var packed: PackedScene = load("res://scenes/player/player_test.tscn") as PackedScene
	_assert(packed != null, "Player test arena loads as PackedScene")
	if packed == null:
		_finish()
		return

	var arena: Node3D = packed.instantiate() as Node3D
	root.add_child(arena)
	await process_frame
	for _i: int in range(5):
		await physics_frame

	var player: CharacterBody3D = arena.get_node_or_null(^"Player") as CharacterBody3D
	_assert(player != null, "Player instance is a CharacterBody3D")
	if player == null:
		_finish()
		return

	var spawn_transform: Transform3D = player.global_transform
	var camera_pivot: Node3D = player.get_node_or_null(^"CameraPivot") as Node3D
	var camera: Camera3D = player.get_node_or_null(^"CameraPivot/Camera3D") as Camera3D
	var movement: Node = player.get_node_or_null(^"MovementController")
	var collision: CollisionShape3D = player.get_node_or_null(^"CollisionShape3D") as CollisionShape3D
	var touch: Control = arena.get_node_or_null(^"TouchControls") as Control

	_assert(camera_pivot != null and camera != null and camera.current, "Player camera is active and nested under CameraPivot")
	_assert(movement != null, "MovementController component is mounted")
	_assert(collision != null and collision.shape is CapsuleShape3D, "Player CapsuleShape3D exists")
	_assert(touch != null, "TouchControls overlay is mounted in test arena")
	if movement == null or camera_pivot == null or collision == null or touch == null:
		_finish()
		return

	var capsule: CapsuleShape3D = collision.shape as CapsuleShape3D

	# 1. Default parameters & speed selection
	_assert(is_equal_approx(float(movement.get("walk_speed")), 5.2), "Default walk speed is 5.2 m/s")
	_assert(is_equal_approx(float(movement.get("sprint_speed")), 8.0), "Default sprint speed is 8.0 m/s")
	_assert(is_equal_approx(float(movement.get("crouch_speed")), 2.8), "Default crouch speed is 2.8 m/s")
	_assert(is_equal_approx(float(movement.call("get_target_speed")), 5.2), "Neutral input selects walk speed")

	input_router.set_virtual_action(&"sprint", true)
	_assert(is_equal_approx(float(movement.call("get_target_speed")), 8.0), "Sprint action selects sprint speed")
	input_router.set_virtual_action(&"crouch", true)
	_assert(is_equal_approx(float(movement.call("get_target_speed")), 2.8), "Crouch action overrides sprint speed")
	input_router.set_virtual_action(&"sprint", false)
	input_router.set_virtual_action(&"crouch", false)

	# 2. Forward movement through physics
	var start_z: float = player.global_position.z
	input_router.set_virtual_action(&"move_forward", true)
	for _i: int in range(30):
		await physics_frame
	input_router.set_virtual_action(&"move_forward", false)
	_assert(player.global_position.z < start_z - 0.5, "Forward input moves the player through physics")

	# 3. Diagonal movement normalization (no speed boost over walk_speed)
	player.call("reset_state", spawn_transform)
	await physics_frame
	input_router.set_virtual_action(&"move_forward", true)
	input_router.set_virtual_action(&"move_right", true)
	for _i: int in range(35):
		await physics_frame
	var diag_speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	input_router.set_virtual_action(&"move_forward", false)
	input_router.set_virtual_action(&"move_right", false)
	_assert(diag_speed > 3.5 and diag_speed <= 5.25, "Diagonal movement does not exceed walk_speed (actual=%.2f)" % diag_speed)

	# 4. Walk -> Sprint transition
	player.call("reset_state", spawn_transform)
	await physics_frame
	input_router.set_virtual_action(&"move_forward", true)
	input_router.set_virtual_action(&"sprint", true)
	for _i: int in range(35):
		await physics_frame
	var sprint_speed_actual: float = Vector2(player.velocity.x, player.velocity.z).length()
	input_router.set_virtual_action(&"sprint", false)
	input_router.set_virtual_action(&"move_forward", false)
	_assert(sprint_speed_actual > 6.5 and sprint_speed_actual <= 8.05, "Sprint reaches higher speed than walk (actual=%.2f)" % sprint_speed_actual)

	# 5. Jump & airborne momentum preservation (bugfix verification)
	player.call("reset_state", spawn_transform)
	for _i: int in range(4):
		await physics_frame
	var floor_y: float = player.global_position.y
	# Force exact flat-floor velocity.y == 0.0 before jumping (reproduces old nested-if bug!)
	player.velocity = Vector3(0.0, 0.0, -5.0)
	input_router.set_virtual_action(&"jump", true)
	await physics_frame
	input_router.set_virtual_action(&"jump", false)
	var peak_y: float = player.global_position.y
	var mid_air_z_speed: float = 0.0
	for i: int in range(38):
		await physics_frame
		peak_y = maxf(peak_y, player.global_position.y)
		if i == 9:
			mid_air_z_speed = absf(player.velocity.z)
		if player.velocity.y < 0.0 and player.global_position.y < peak_y - 0.05:
			break
	var air_z_speed: float = absf(player.velocity.z)
	_assert(peak_y > floor_y + 0.85, "Jump reaches expected apex even when velocity.y was 0.0 (peak_dy=%.2f)" % (peak_y - floor_y))
	_assert(mid_air_z_speed > 3.5 and air_z_speed > 2.5, "Airborne deceleration preserves horizontal momentum (mid=%.2f end=%.2f)" % [mid_air_z_speed, air_z_speed])

	# 6. Physical crouch reduces capsule height
	player.call("reset_state", spawn_transform)
	await physics_frame
	var crouch_events: Array[bool] = []
	var on_crouch: Callable = func(state: bool) -> void: crouch_events.append(state)
	movement.crouch_state_changed.connect(on_crouch)

	input_router.set_virtual_action(&"crouch", true)
	for _i: int in range(20):
		await physics_frame
	_assert(capsule.height < 1.25, "Crouch physically shrinks capsule height (actual=%.2f)" % capsule.height)
	_assert(crouch_events.has(true), "MovementController emits crouch_state_changed(true)")

	# 7. Attempt to stand underneath LowCeiling obstacle (1.35m clearance at z=-6)
	player.global_position = Vector3(0.0, 0.01, -6.0)
	input_router.set_virtual_action(&"crouch", false)
	input_router.set_virtual_action(&"sprint", true)
	for _i: int in range(15):
		await physics_frame
	_assert(capsule.height < 1.25, "Player cannot stand up beneath low ceiling obstacle (actual=%.2f)" % capsule.height)
	_assert(bool(movement.get("is_crouching")) == true, "Forced crouch keeps is_crouching = true")
	_assert(is_equal_approx(float(movement.call("get_target_speed")), 2.8), "Forced crouch blocks sprint speed under low ceiling")
	input_router.set_virtual_action(&"sprint", false)

	# Move out from under ceiling and confirm standing recovers
	player.global_position = spawn_transform.origin
	for _i: int in range(20):
		await physics_frame
	_assert(is_equal_approx(capsule.height, 1.8), "Player stands back up when ceiling is clear (actual=%.2f)" % capsule.height)
	_assert(crouch_events.has(false), "MovementController emits crouch_state_changed(false)")
	movement.crouch_state_changed.disconnect(on_crouch)

	# 8. Camera pitch clamping, yaw rotation, invert Y, and stale delta drain
	var orig_invert: bool = settings_manager.invert_y_axis
	var orig_sens: float = settings_manager.mouse_sensitivity
	settings_manager.invert_y_axis = false
	settings_manager.mouse_sensitivity = 0.2

	camera_pivot.call("set_pitch_degrees", 120.0)
	_assert(is_equal_approx(float(camera_pivot.get("pitch_degrees")), 85.0), "Camera pitch clamps at +85 deg")
	camera_pivot.call("set_pitch_degrees", -120.0)
	_assert(is_equal_approx(float(camera_pivot.get("pitch_degrees")), -85.0), "Camera pitch clamps at -85 deg")

	player.call("reset_state", spawn_transform)
	var mouse_ev := InputEventMouseMotion.new()
	mouse_ev.relative = Vector2(50.0, 25.0)
	input_router._input(mouse_ev)
	camera_pivot.call("update_camera", player, 0.016)
	var yaw_deg: float = rad_to_deg(player.rotation.y)
	var pitch_deg: float = float(camera_pivot.get("pitch_degrees"))
	_assert(is_equal_approx(yaw_deg, -10.0), "Mouse X rotates player yaw (actual=%.2f)" % yaw_deg)
	_assert(is_equal_approx(pitch_deg, -5.0), "Mouse Y rotates camera pitch (actual=%.2f)" % pitch_deg)

	# Test invert Y
	player.call("reset_state", spawn_transform)
	settings_manager.invert_y_axis = true
	var mouse_ev2 := InputEventMouseMotion.new()
	mouse_ev2.relative = Vector2(0.0, 25.0)
	input_router._input(mouse_ev2)
	camera_pivot.call("update_camera", player, 0.016)
	_assert(is_equal_approx(float(camera_pivot.get("pitch_degrees")), 5.0), "Invert Y reverses pitch direction")

	# Simultaneous mouse delta during gamepad mode must be drained without camera jump
	player.call("reset_state", spawn_transform)
	settings_manager.invert_y_axis = false
	var stick_ev := InputEventJoypadMotion.new()
	stick_ev.axis = JOY_AXIS_RIGHT_X
	stick_ev.axis_value = 0.8
	input_router._input(stick_ev)
	input_router.submit_virtual_look(Vector2(200.0, 200.0))
	# Force back to gamepad after submit_virtual_look switched to touch
	input_router._input(stick_ev)
	camera_pivot.call("update_camera", player, 0.016)
	_assert(input_router.consume_look_delta() == Vector2.ZERO, "CameraController drains stale pointer delta in gamepad mode")

	settings_manager.invert_y_axis = orig_invert
	settings_manager.mouse_sensitivity = orig_sens

	# 9. Multi-touch simulation (joystick + simultaneous fire + look + focus clear)
	touch.set("visible", true)
	touch.size = Vector2(1280.0, 720.0)
	var t_move := InputEventScreenTouch.new()
	t_move.index = 0
	t_move.pressed = true
	t_move.position = Vector2(112.0, 560.0) # Above joystick center -> move_forward
	touch._input(t_move)

	var fire_rect: Rect2 = touch.call("_button_rect", "fire")
	var t_fire := InputEventScreenTouch.new()
	t_fire.index = 1
	t_fire.pressed = true
	t_fire.position = fire_rect.get_center()
	touch._input(t_fire)

	var t_look_start := InputEventScreenTouch.new()
	t_look_start.index = 2
	t_look_start.pressed = true
	t_look_start.position = Vector2(800.0, 240.0)
	touch._input(t_look_start)

	var t_look_drag := InputEventScreenDrag.new()
	t_look_drag.index = 2
	t_look_drag.position = Vector2(818.0, 248.0)
	t_look_drag.relative = Vector2(18.0, 8.0)
	touch._input(t_look_drag)

	_assert(input_router.is_action_pressed(&"move_forward"), "Multi-touch joystick presses move_forward")
	_assert(input_router.is_action_pressed(&"fire"), "Multi-touch button presses fire simultaneously")
	_assert(input_router.consume_look_delta() == Vector2(18.0, 8.0), "Multi-touch look drag accumulates delta simultaneously")

	# Test independent touch_sensitivity vs mouse_sensitivity
	player.call("reset_state", spawn_transform)
	var orig_touch_sens: float = settings_manager.touch_sensitivity
	settings_manager.mouse_sensitivity = 0.1
	settings_manager.touch_sensitivity = 0.4
	input_router.submit_virtual_look(Vector2(25.0, 0.0))
	camera_pivot.call("update_camera", player, 0.016)
	var touch_yaw_deg: float = rad_to_deg(player.rotation.y)
	_assert(is_equal_approx(touch_yaw_deg, -10.0), "Touch look uses independent touch_sensitivity (actual=%.2f)" % touch_yaw_deg)
	settings_manager.touch_sensitivity = orig_touch_sens

	# Second finger on left side must NOT steal or clear the active joystick
	var t_move_extra := InputEventScreenTouch.new()
	t_move_extra.index = 5
	t_move_extra.pressed = true
	t_move_extra.position = Vector2(220.0, 320.0)
	touch._input(t_move_extra)
	t_move_extra.pressed = false
	touch._input(t_move_extra)
	_assert(input_router.is_action_pressed(&"move_forward"), "Second left-side finger release does not clear active joystick")

	# Touch reload & switch_weapon buttons
	var reload_rect: Rect2 = touch.call("_button_rect", "reload")
	var t_reload := InputEventScreenTouch.new()
	t_reload.index = 6
	t_reload.pressed = true
	t_reload.position = reload_rect.get_center()
	touch._input(t_reload)
	var swap_rect: Rect2 = touch.call("_button_rect", "switch_weapon")
	var t_swap := InputEventScreenTouch.new()
	t_swap.index = 7
	t_swap.pressed = true
	t_swap.position = swap_rect.get_center()
	touch._input(t_swap)
	_assert(input_router.is_action_pressed(&"reload"), "Touch RELOAD button triggers reload action")
	_assert(input_router.is_action_pressed(&"switch_weapon"), "Touch SWAP button triggers switch_weapon action")

	# Simulate Android pause / focus loss -> clears all stuck touches & actions
	touch.call("clear_all_touches")
	_assert(not input_router.is_action_pressed(&"move_forward"), "clear_all_touches releases stuck move_forward")
	_assert(not input_router.is_action_pressed(&"fire"), "clear_all_touches releases stuck fire")
	_assert(not input_router.is_action_pressed(&"reload"), "clear_all_touches releases stuck reload")
	_assert(not input_router.is_action_pressed(&"switch_weapon"), "clear_all_touches releases stuck switch_weapon")

	# Global pause state sync via GameManager
	var game_manager: Node = root.get_node_or_null(^"GameManager")
	if game_manager != null:
		game_manager.set_game_state(game_manager.GameState.IN_MATCH)
		var pause_ev := InputEventAction.new()
		pause_ev.action = &"pause"
		pause_ev.pressed = true
		camera_pivot._unhandled_input(pause_ev)
		_assert(game_manager.current_state == game_manager.GameState.PAUSED, "Pause action transitions GameManager to PAUSED")
		game_manager.set_game_state(game_manager.GameState.IN_MATCH)

	# 10. Clean state reset (no residual velocity/crouch/pitch)
	player.velocity = Vector3(4.0, 3.0, -5.0)
	camera_pivot.call("set_pitch_degrees", 45.0)
	player.call("reset_state", spawn_transform)
	_assert(player.velocity == Vector3.ZERO, "reset_state zeroes player velocity")
	_assert(is_equal_approx(float(camera_pivot.get("pitch_degrees")), 0.0), "reset_state resets camera pitch to 0")
	_assert(is_equal_approx(capsule.height, 1.8), "reset_state restores standing capsule height")

	# 11. Honest non-executed hardware scenarios
	_mark_not_run("Physical gamepad right/left stick & triggers", "No physical gamepad attached in container")
	_mark_not_run("Android touchscreen & aspect ratios on device", "No Android SDK/APK/physical device available")
	_mark_not_run("Visual F6 rendering & real FPS measurement", "Headless dummy renderer (no Vulkan GPU / display server)")

	input_router.release_all_virtual_actions()
	arena.queue_free()
	await process_frame
	_finish()


func _finish() -> void:
	print("==========================================================")
	print(" PHASE 02 SUMMARY: PASSED=%d | FAILED=%d | NOT_RUN=%d" % [_passed, _failed, _not_run])
	if not _failures.is_empty():
		print(" FAILURES:")
		for failure: String in _failures:
			print("  - ", failure)
	print("==========================================================")
	quit(1 if _failed > 0 else 0)
