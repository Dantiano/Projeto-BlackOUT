extends Node
## Device-agnostic input facade. Gameplay reads actions through this singleton.
## Touch controls feed the same InputMap actions using set_virtual_action().
## Sensitivity and invert-Y scaling are applied by the consumer (Phase 02 camera controller).

signal input_device_changed(device_name: String)

const MOVE_DEADZONE: float = 0.18
const LOOK_DEADZONE: float = 0.12

const TRACKED_ACTIONS: Array[StringName] = [
	&"move_forward",
	&"move_back",
	&"move_left",
	&"move_right",
	&"fire",
	&"aim",
	&"reload",
	&"jump",
	&"crouch",
	&"sprint",
	&"slide",
	&"switch_weapon",
	&"interact",
	&"pause",
]

var active_device: String = "keyboard_mouse"
var _look_delta: Vector2 = Vector2.ZERO
var _virtual_pressed: Dictionary = {}


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_set_active_device("keyboard_mouse")
		_look_delta += event.relative
	elif event is InputEventJoypadMotion:
		if absf(event.axis_value) > LOOK_DEADZONE:
			_set_active_device("gamepad")
	elif event is InputEventJoypadButton:
		_set_active_device("gamepad")
	elif event is InputEventKey:
		if not event.echo:
			_set_active_device("keyboard_mouse")
	elif event is InputEventMouseButton:
		_set_active_device("keyboard_mouse")
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		_set_active_device("touch")


func get_move_vector() -> Vector2:
	var x: float = Input.get_action_strength(&"move_right") - Input.get_action_strength(&"move_left")
	var y: float = Input.get_action_strength(&"move_back") - Input.get_action_strength(&"move_forward")
	var value := Vector2(x, y)
	return value.limit_length(1.0) if value.length() > MOVE_DEADZONE else Vector2.ZERO


func consume_look_delta() -> Vector2:
	var result: Vector2 = _look_delta
	_look_delta = Vector2.ZERO
	return result


func is_action_pressed(action_name: StringName) -> bool:
	return Input.is_action_pressed(action_name)


func is_action_just_pressed(action_name: StringName) -> bool:
	return Input.is_action_just_pressed(action_name)


func is_action_just_released(action_name: StringName) -> bool:
	return Input.is_action_just_released(action_name)


func get_action_strength(action_name: StringName) -> float:
	return Input.get_action_strength(action_name)


func get_look_axis() -> Vector2:
	var pads: Array[int] = Input.get_connected_joypads()
	if pads.is_empty():
		return Vector2.ZERO
	var device_id: int = pads[0]
	var joy_x: float = Input.get_joy_axis(device_id, JOY_AXIS_RIGHT_X)
	var joy_y: float = Input.get_joy_axis(device_id, JOY_AXIS_RIGHT_Y)
	var axis := Vector2(joy_x, joy_y)
	var length: float = axis.length()
	if length <= LOOK_DEADZONE:
		return Vector2.ZERO
	# Smoothly rescale radial magnitude from [LOOK_DEADZONE..1.0] to [0.0..1.0] to avoid snap-in.
	var scaled_length: float = clampf((length - LOOK_DEADZONE) / (1.0 - LOOK_DEADZONE), 0.0, 1.0)
	return axis.normalized() * scaled_length


func set_virtual_action(action_name: StringName, pressed: bool, strength: float = 1.0) -> void:
	## Touch UI calls this method to feed the same InputMap actions.
	if not InputMap.has_action(action_name):
		push_warning("Unknown virtual input action: %s" % action_name)
		return

	if pressed:
		_virtual_pressed[action_name] = true
		Input.action_press(action_name, clampf(strength, 0.0, 1.0))
	else:
		_virtual_pressed.erase(action_name)
		Input.action_release(action_name)
	_set_active_device("touch")


func submit_virtual_look(delta: Vector2) -> void:
	## Touch-look controls call this while the user drags the look region.
	_look_delta += delta
	_set_active_device("touch")


func release_all_virtual_actions() -> void:
	for action_name: StringName in TRACKED_ACTIONS:
		if InputMap.has_action(action_name):
			Input.action_release(action_name)
	_virtual_pressed.clear()


func get_missing_input_actions() -> Array[StringName]:
	var missing: Array[StringName] = []
	for action_name: StringName in TRACKED_ACTIONS:
		if not InputMap.has_action(action_name):
			missing.append(action_name)
	return missing


func _set_active_device(device_name: String) -> void:
	if active_device == device_name:
		return
	active_device = device_name
	input_device_changed.emit(active_device)
