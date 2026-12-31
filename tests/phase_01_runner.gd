extends SceneTree
## Automated Phase 01 native runtime test runner for Godot 4.8-stable.
## Execute with:
##   godot --headless --path . --script res://tests/phase_01_runner.gd

var _passed: int = 0
var _failed: int = 0
var _not_run: int = 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("[PASS] ", label)
	else:
		_failed += 1
		_failures.append(label)
		print("[FAIL] ", label)


func _assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		_passed += 1
		print("[PASS] ", label)
	else:
		_failed += 1
		var msg: String = "%s (expected=%s actual=%s)" % [label, str(expected), str(actual)]
		_failures.append(msg)
		print("[FAIL] ", msg)


func _mark_not_run(label: String, reason: String) -> void:
	_not_run += 1
	print("[NOT_RUN] %s — %s" % [label, reason])


func _run_all() -> void:
	print("==========================================================")
	print(" PROJECT BLACKOUT — PHASE 01 NATIVE RUNTIME TEST SUITE")
	print(" Godot: ", Engine.get_version_info().string)
	print(" Rendering method: ", RenderingServer.get_current_rendering_method())
	print("==========================================================")

	var game_manager: Node = root.get_node_or_null(^"GameManager")
	var scene_manager: Node = root.get_node_or_null(^"SceneManager")
	var settings_manager: Node = root.get_node_or_null(^"SettingsManager")
	var input_router: Node = root.get_node_or_null(^"InputRouter")

	_assert_true(game_manager != null, "Autoload GameManager mounted")
	_assert_true(scene_manager != null, "Autoload SceneManager mounted")
	_assert_true(settings_manager != null, "Autoload SettingsManager mounted")
	_assert_true(input_router != null, "Autoload InputRouter mounted")

	if game_manager == null or scene_manager == null or settings_manager == null or input_router == null:
		_finish()
		return

	_test_game_manager(game_manager)
	await _test_scene_manager(scene_manager, game_manager)
	_test_settings_manager(settings_manager)
	_test_input_map()
	_test_input_router(input_router)
	await _test_boot_scene()

	_mark_not_run("InputRouter physical gamepad", "No physical gamepad attached in headless Linux container")
	_mark_not_run("Android APK export & device launch", "Android SDK/JDK/export templates/device unavailable")
	_mark_not_run("Visual GPU rendering / FPS", "Headless dummy renderer (no Vulkan GPU / display server)")

	_finish()


func _test_game_manager(gm: Node) -> void:
	print("\n--- GameManager ---")
	var emitted: Array[int] = []
	var cb: Callable = func(new_state: int) -> void:
		emitted.append(new_state)
	gm.game_state_changed.connect(cb)

	gm.set_game_state(gm.GameState.BOOT)
	_assert_eq(gm.current_state, gm.GameState.BOOT, "GameManager initial/reset state is BOOT")
	_assert_eq(gm.get_state_name(), "BOOT", "GameManager.get_state_name() returns BOOT")
	_assert_eq(gm.is_in_match(), false, "GameManager.is_in_match() is false in BOOT")

	gm.set_game_state(gm.GameState.MENU)
	_assert_eq(gm.previous_state, gm.GameState.BOOT, "GameManager tracks previous_state BOOT -> MENU")
	_assert_eq(gm.current_state, gm.GameState.MENU, "GameManager current_state is MENU")
	_assert_eq(emitted.size(), 1, "GameManager emits game_state_changed on transition")

	gm.set_game_state(gm.GameState.MENU)
	_assert_eq(emitted.size(), 1, "GameManager ignores redundant same-state transition")

	gm.set_game_state(gm.GameState.IN_MATCH)
	_assert_eq(gm.is_in_match(), true, "GameManager.is_in_match() is true in IN_MATCH")
	_assert_eq(gm.previous_state, gm.GameState.MENU, "GameManager tracks previous_state MENU -> IN_MATCH")

	gm.set_game_state(gm.GameState.BOOT)
	gm.game_state_changed.disconnect(cb)


func _test_scene_manager(sm: Node, gm: Node) -> void:
	print("\n--- SceneManager ---")
	var events: Array[String] = []
	var on_started: Callable = func(p: String) -> void: events.append("started:" + p)
	var on_finished: Callable = func(p: String) -> void: events.append("finished:" + p)
	var on_failed: Callable = func(p: String, _r: String) -> void: events.append("failed:" + p)
	sm.scene_change_started.connect(on_started)
	sm.scene_change_finished.connect(on_finished)
	sm.scene_change_failed.connect(on_failed)

	gm.set_game_state(gm.GameState.MENU)
	sm.change_scene("")
	_assert_true(events.has("failed:"), "SceneManager rejects empty scene path")
	_assert_eq(gm.current_state, gm.GameState.MENU, "SceneManager preserves state on empty path")

	sm.change_scene("res://scenes/does_not_exist.tscn")
	_assert_true(events.has("failed:res://scenes/does_not_exist.tscn"), "SceneManager rejects missing scene path")
	_assert_eq(gm.current_state, gm.GameState.MENU, "SceneManager preserves state on missing scene")
	_assert_eq(sm.is_transitioning(), false, "SceneManager lock released after missing scene error")

	events.clear()
	sm.change_scene("res://scenes/boot/boot.tscn")
	_assert_eq(sm.is_transitioning(), true, "SceneManager locks concurrent transitions immediately")
	sm.change_scene("res://scenes/boot/boot.tscn")
	_assert_eq(events.size(), 1, "SceneManager ignores concurrent transition while active")
	await process_frame
	await process_frame
	_assert_eq(sm.is_transitioning(), false, "SceneManager unlocks after process_frame")
	_assert_true(events.has("started:res://scenes/boot/boot.tscn"), "SceneManager emitted scene_change_started")
	_assert_true(events.has("finished:res://scenes/boot/boot.tscn"), "SceneManager emitted scene_change_finished")

	sm.scene_change_started.disconnect(on_started)
	sm.scene_change_finished.disconnect(on_finished)
	sm.scene_change_failed.disconnect(on_failed)


func _test_settings_manager(st: Node) -> void:
	print("\n--- SettingsManager ---")
	var path: String = st.SETTINGS_PATH
	var existed: bool = FileAccess.file_exists(path)
	var backup: String = ""
	if existed:
		backup = FileAccess.get_file_as_string(path)

	var change_count: Array[int] = [0]
	var cb: Callable = func() -> void: change_count[0] += 1
	st.settings_changed.connect(cb)

	# Defaults and clean save/reload
	st.reset_to_defaults(true)
	_assert_eq(st.master_volume, 1.0, "SettingsManager default master_volume = 1.0")
	_assert_eq(st.quality_preset, "medium", "SettingsManager default quality_preset = medium")
	_assert_true(FileAccess.file_exists(path), "SettingsManager writes config file to user://")

	st.master_volume = 0.42
	st.mouse_sensitivity = 0.55
	st.gamepad_sensitivity = 4.25
	st.invert_y_axis = true
	st.quality_preset = "HIGH"
	_assert_eq(st.save_settings(), true, "SettingsManager.save_settings() returns true")

	st.master_volume = 0.99
	st.quality_preset = "low"
	var load_err: Error = st.load_settings()
	_assert_eq(load_err, OK, "SettingsManager.load_settings() returns OK for valid file")
	_assert_true(is_equal_approx(st.master_volume, 0.42), "SettingsManager persists master_volume")
	_assert_true(is_equal_approx(st.mouse_sensitivity, 0.55), "SettingsManager persists mouse_sensitivity")
	_assert_true(is_equal_approx(st.gamepad_sensitivity, 4.25), "SettingsManager persists gamepad_sensitivity")
	_assert_eq(st.invert_y_axis, true, "SettingsManager persists invert_y_axis")
	_assert_eq(st.quality_preset, "high", "SettingsManager normalizes quality_preset to lowercase")

	# Out-of-range clamping and invalid preset allowlist
	st.master_volume = 99.0
	st.mouse_sensitivity = -5.0
	st.gamepad_sensitivity = 50.0
	st.quality_preset = "ultra_raytrace"
	st.save_settings()
	st.load_settings()
	_assert_eq(st.master_volume, 1.0, "SettingsManager clamps master_volume max to 1.0")
	_assert_eq(st.mouse_sensitivity, 0.01, "SettingsManager clamps mouse_sensitivity min to 0.01")
	_assert_eq(st.gamepad_sensitivity, 10.0, "SettingsManager clamps gamepad_sensitivity max to 10.0")
	_assert_eq(st.quality_preset, "medium", "SettingsManager rejects invalid quality_preset")

	# Invalid types inside well-formed cfg
	var bad_types := FileAccess.open(path, FileAccess.WRITE)
	bad_types.store_string("[audio]\nmaster_volume=\"abc\"\n[input]\nmouse_sensitivity=\"bad\"\ninvert_y_axis=\"nope\"\n[graphics]\nquality_preset=123\n")
	bad_types.close()
	st.load_settings()
	_assert_eq(st.master_volume, 1.0, "SettingsManager recovers default float from string value")
	_assert_eq(st.mouse_sensitivity, 0.12, "SettingsManager recovers default sensitivity from string value")
	_assert_eq(st.invert_y_axis, false, "SettingsManager recovers default bool from string value")
	_assert_eq(st.quality_preset, "medium", "SettingsManager recovers default preset from int value")

	# Completely corrupted cfg (invalid unclosed section / value syntax for ConfigFile)
	var corrupt := FileAccess.open(path, FileAccess.WRITE)
	corrupt.store_string("[audio]\nmaster_volume = [unclosed\n")
	corrupt.close()
	var corrupt_err: Error = st.load_settings()
	_assert_true(corrupt_err != OK, "SettingsManager reports non-OK error on corrupted file (err=%d)" % corrupt_err)
	_assert_eq(st.master_volume, 1.0, "SettingsManager restores defaults on corrupted file")
	_assert_eq(st.quality_preset, "medium", "SettingsManager restores preset default on corrupted file")

	# Missing file recovery
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var missing_err: Error = st.load_settings()
	_assert_eq(missing_err, ERR_FILE_NOT_FOUND, "SettingsManager distinguishes ERR_FILE_NOT_FOUND")
	_assert_eq(st.mouse_sensitivity, 0.12, "SettingsManager keeps defaults when file missing")
	_assert_true(change_count[0] > 0, "SettingsManager emitted settings_changed signal")

	st.settings_changed.disconnect(cb)

	# Restore original user state cleanly
	if existed:
		var restore := FileAccess.open(path, FileAccess.WRITE)
		restore.store_string(backup)
		restore.close()
		st.load_settings()
	else:
		st.reset_to_defaults(false)


func _test_input_map() -> void:
	print("\n--- InputMap ---")
	var required: Array[StringName] = [
		&"move_forward", &"move_back", &"move_left", &"move_right",
		&"fire", &"aim", &"reload", &"jump", &"crouch",
		&"sprint", &"slide", &"switch_weapon", &"interact", &"pause",
	]
	for act: StringName in required:
		_assert_true(InputMap.has_action(act), "InputMap defines action '%s'" % act)

	var seen_bindings: Dictionary = {}
	var duplicates: Array[String] = []
	for act: StringName in required:
		for ev: InputEvent in InputMap.action_get_events(act):
			var token: String = ""
			if ev is InputEventKey:
				token = "KEY:%d" % ev.physical_keycode
			elif ev is InputEventMouseButton:
				token = "MOUSE:%d" % ev.button_index
			elif ev is InputEventJoypadButton:
				token = "JOY_BTN:%d" % ev.button_index
			elif ev is InputEventJoypadMotion:
				var sign_str: String = "+" if ev.axis_value >= 0.0 else "-"
				token = "JOY_AXIS:%d:%s" % [ev.axis, sign_str]
			if token.is_empty():
				continue
			if seen_bindings.has(token):
				duplicates.append("%s (%s vs %s)" % [token, str(seen_bindings[token]), str(act)])
			else:
				seen_bindings[token] = act

	_assert_eq(duplicates.size(), 0, "InputMap has zero duplicate key/mouse/gamepad bindings: %s" % str(duplicates))
	_assert_true(seen_bindings.has("JOY_AXIS:0:+") and seen_bindings.has("JOY_AXIS:0:-"), "InputMap includes Left Stick X axes")
	_assert_true(seen_bindings.has("JOY_AXIS:1:+") and seen_bindings.has("JOY_AXIS:1:-"), "InputMap includes Left Stick Y axes")
	_assert_true(seen_bindings.has("JOY_AXIS:5:+") and seen_bindings.get("JOY_AXIS:5:+") == &"fire", "InputMap maps RT (axis 5) to fire")
	_assert_true(seen_bindings.has("JOY_AXIS:4:+") and seen_bindings.get("JOY_AXIS:4:+") == &"aim", "InputMap maps LT (axis 4) to aim")
	_assert_true(seen_bindings.get("JOY_BTN:6") == &"pause", "InputMap maps Start (button 6) exclusively to pause")
	_assert_true(seen_bindings.get("KEY:4194325") == &"sprint" and seen_bindings.get("KEY:4194326") == &"slide", "InputMap separates sprint (Shift) and slide (Ctrl)")
	_assert_true(seen_bindings.get("JOY_BTN:7") == &"sprint" and seen_bindings.get("JOY_BTN:8") == &"slide", "InputMap separates sprint (L3) and slide (R3)")


func _test_input_router(ir: Node) -> void:
	print("\n--- InputRouter ---")
	var missing: Array[StringName] = ir.get_missing_input_actions()
	_assert_eq(missing.size(), 0, "InputRouter.get_missing_input_actions() is empty")

	var devices: Array[String] = []
	var cb: Callable = func(d: String) -> void: devices.append(d)
	ir.input_device_changed.connect(cb)

	# Virtual touch action press/release
	ir.set_virtual_action(&"fire", true, 0.85)
	_assert_eq(ir.is_action_pressed(&"fire"), true, "InputRouter virtual action press registers")
	_assert_true(is_equal_approx(ir.get_action_strength(&"fire"), 0.85), "InputRouter preserves analog strength")
	_assert_eq(ir.active_device, "touch", "InputRouter switches active_device to touch")

	ir.set_virtual_action(&"fire", false)
	_assert_eq(ir.is_action_pressed(&"fire"), false, "InputRouter virtual action release clears")

	# Diagonal move normalization & deadzone
	ir.set_virtual_action(&"move_right", true, 1.0)
	ir.set_virtual_action(&"move_forward", true, 1.0)
	var move_vec: Vector2 = ir.get_move_vector()
	_assert_true(move_vec.length() <= 1.001 and move_vec.length() > 0.99, "InputRouter normalizes diagonal move vector to length <= 1.0")
	ir.set_virtual_action(&"move_right", false)
	ir.set_virtual_action(&"move_forward", false)
	_assert_eq(ir.get_move_vector(), Vector2.ZERO, "InputRouter returns Vector2.ZERO when released")

	# Sub-deadzone virtual input should yield ZERO vector
	ir.set_virtual_action(&"move_right", true, 0.1)
	_assert_eq(ir.get_move_vector(), Vector2.ZERO, "InputRouter applies MOVE_DEADZONE (0.18)")
	ir.set_virtual_action(&"move_right", false)

	# Virtual look delta consumption
	ir.submit_virtual_look(Vector2(12.5, -4.0))
	var delta1: Vector2 = ir.consume_look_delta()
	var delta2: Vector2 = ir.consume_look_delta()
	_assert_eq(delta1, Vector2(12.5, -4.0), "InputRouter.consume_look_delta() returns accumulated delta")
	_assert_eq(delta2, Vector2.ZERO, "InputRouter.consume_look_delta() resets delta after read")

	# Device switch filtering: joypad drift below LOOK_DEADZONE must NOT steal active_device
	var drift_ev := InputEventJoypadMotion.new()
	drift_ev.axis = JOY_AXIS_RIGHT_X
	drift_ev.axis_value = 0.04
	ir._input(drift_ev)
	_assert_eq(ir.active_device, "touch", "InputRouter ignores sub-deadzone joypad drift")

	# Strong joypad motion MUST switch active_device
	var stick_ev := InputEventJoypadMotion.new()
	stick_ev.axis = JOY_AXIS_RIGHT_X
	stick_ev.axis_value = 0.75
	ir._input(stick_ev)
	_assert_eq(ir.active_device, "gamepad", "InputRouter switches to gamepad above LOOK_DEADZONE")

	# Key echo MUST NOT switch device back
	var echo_ev := InputEventKey.new()
	echo_ev.keycode = KEY_W
	echo_ev.pressed = true
	echo_ev.echo = true
	ir._input(echo_ev)
	_assert_eq(ir.active_device, "gamepad", "InputRouter ignores key echo events")

	# Real non-echo key MUST switch back
	var key_ev := InputEventKey.new()
	key_ev.keycode = KEY_W
	key_ev.pressed = true
	key_ev.echo = false
	ir._input(key_ev)
	_assert_eq(ir.active_device, "keyboard_mouse", "InputRouter switches to keyboard_mouse on real key press")

	# Mouse motion accumulates look delta
	var mouse_ev := InputEventMouseMotion.new()
	mouse_ev.relative = Vector2(3.0, 2.0)
	ir._input(mouse_ev)
	_assert_eq(ir.consume_look_delta(), Vector2(3.0, 2.0), "InputRouter accumulates InputEventMouseMotion relative delta")

	# release_all_virtual_actions must clear pause as well
	ir.set_virtual_action(&"pause", true, 1.0)
	ir.set_virtual_action(&"sprint", true, 1.0)
	ir.set_virtual_action(&"slide", true, 1.0)
	ir.release_all_virtual_actions()
	_assert_eq(ir.is_action_pressed(&"pause"), false, "InputRouter.release_all_virtual_actions() releases pause")
	_assert_eq(ir.is_action_pressed(&"sprint"), false, "InputRouter.release_all_virtual_actions() releases sprint")
	_assert_eq(ir.is_action_pressed(&"slide"), false, "InputRouter.release_all_virtual_actions() releases slide")
	_assert_true(devices.size() >= 3, "InputRouter emitted input_device_changed across devices")

	ir.input_device_changed.disconnect(cb)


func _test_boot_scene() -> void:
	print("\n--- Boot Scene ---")
	var packed: PackedScene = load("res://scenes/boot/boot.tscn") as PackedScene
	_assert_true(packed != null, "boot.tscn loads as PackedScene")
	if packed == null:
		return

	var instance: Node = packed.instantiate()
	root.add_child(instance)
	await process_frame

	var env: Node = instance.get_node_or_null(^"WorldEnvironment")
	var light: Node = instance.get_node_or_null(^"DirectionalLight3D")
	var cam: Camera3D = instance.get_node_or_null(^"Camera3D") as Camera3D
	var floor_mesh: MeshInstance3D = instance.get_node_or_null(^"Floor") as MeshInstance3D
	var status: Label = instance.get_node_or_null(^"CanvasLayer/Status") as Label

	_assert_true(env != null, "boot.tscn has WorldEnvironment")
	_assert_true(light != null, "boot.tscn has DirectionalLight3D")
	_assert_true(cam != null and cam.current, "boot.tscn has active Camera3D")
	_assert_true(floor_mesh != null and floor_mesh.mesh != null, "boot.tscn has Floor MeshInstance3D")
	_assert_true(status != null and status.text.contains("Renderizador ativo:"), "boot.tscn Status label populated by foundation_demo.gd")
	_assert_eq(RenderingServer.get_current_rendering_method(), "mobile", "Active rendering method is 'mobile'")

	instance.queue_free()
	await process_frame


func _finish() -> void:
	print("\n==========================================================")
	print(" SUMMARY: PASSED=%d | FAILED=%d | NOT_RUN=%d" % [_passed, _failed, _not_run])
	if not _failures.is_empty():
		print(" FAILURES:")
		for f: String in _failures:
			print("  - ", f)
	print("==========================================================")
	quit(1 if _failed > 0 else 0)
