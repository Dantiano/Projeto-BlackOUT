extends Node3D
## First-person look: mouse/touch use pixel deltas with independent sensitivities;
## gamepad uses a time-scaled right stick. Mouse capture is unified with GameManager pause state.

@export var minimum_pitch_degrees: float = -85.0
@export var maximum_pitch_degrees: float = 85.0
@export var gamepad_look_rate: float = 120.0

var pitch_degrees: float = 0.0
var last_look_input: Vector2 = Vector2.ZERO


func _ready() -> void:
	if not GameManager.game_state_changed.is_connected(_on_game_state_changed):
		GameManager.game_state_changed.connect(_on_game_state_changed)
	_apply_mouse_mode_for_state(GameManager.current_state)


func _exit_tree() -> void:
	if GameManager.game_state_changed.is_connected(_on_game_state_changed):
		GameManager.game_state_changed.disconnect(_on_game_state_changed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		if GameManager.current_state == GameManager.GameState.PAUSED:
			GameManager.set_game_state(GameManager.GameState.IN_MATCH)
		else:
			GameManager.set_game_state(GameManager.GameState.PAUSED)
		return

	if (
		not OS.has_feature("mobile")
		and GameManager.current_state != GameManager.GameState.PAUSED
		and event is InputEventMouseButton
		and (event as InputEventMouseButton).pressed
		and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE
	):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func update_camera(body: CharacterBody3D, delta: float) -> void:
	if body == null or delta <= 0.0:
		return
	# Always drain accumulated pointer input so switching from gamepad cannot cause a stale camera jump.
	var pointer_delta: Vector2 = InputRouter.consume_look_delta()
	if GameManager.current_state == GameManager.GameState.PAUSED:
		last_look_input = Vector2.ZERO
		return

	var invert_y: float = -1.0 if SettingsManager.invert_y_axis else 1.0
	if InputRouter.active_device == "gamepad":
		var stick: Vector2 = InputRouter.get_look_axis()
		last_look_input = stick * 8.0
		var yaw_degrees: float = stick.x * gamepad_look_rate * SettingsManager.gamepad_sensitivity * delta
		var pitch_delta: float = stick.y * gamepad_look_rate * SettingsManager.gamepad_sensitivity * delta * invert_y
		body.rotate_y(deg_to_rad(-yaw_degrees))
		_set_pitch(pitch_degrees - pitch_delta)
	else:
		var sensitivity: float = (
			SettingsManager.touch_sensitivity
			if InputRouter.active_device == "touch"
			else SettingsManager.mouse_sensitivity
		)
		last_look_input = pointer_delta
		body.rotate_y(deg_to_rad(-pointer_delta.x * sensitivity))
		_set_pitch(pitch_degrees - pointer_delta.y * sensitivity * invert_y)


func set_pitch_degrees(value: float) -> void:
	_set_pitch(value)


func reset_look() -> void:
	last_look_input = Vector2.ZERO
	_set_pitch(0.0)


func _on_game_state_changed(new_state: int) -> void:
	_apply_mouse_mode_for_state(new_state)


func _apply_mouse_mode_for_state(state: int) -> void:
	if OS.has_feature("mobile"):
		return
	if state == GameManager.GameState.PAUSED or state == GameManager.GameState.MENU or state == GameManager.GameState.RESULTS:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _set_pitch(value: float) -> void:
	pitch_degrees = clampf(value, minimum_pitch_degrees, maximum_pitch_degrees)
	rotation.x = deg_to_rad(pitch_degrees)
