extends Control
## Lightweight responsive multi-touch overlay. All gameplay input is routed through InputRouter.
## Prevents secondary left-side touches from hijacking or clearing the active joystick.

@export var force_visible_on_desktop: bool = false
@export var base_joystick_radius: float = 84.0
@export var base_button_diameter: float = 72.0

const JOYSTICK_DEADZONE: float = 0.16
const REFERENCE_WIDTH: float = 1280.0
const REFERENCE_HEIGHT: float = 720.0
const MIN_UI_SCALE: float = 0.65
const MAX_UI_SCALE: float = 1.35

var _touch_roles: Dictionary = {}
var _button_actions: Dictionary = {}
var _joystick_knob_offset: Vector2 = Vector2.ZERO
var _move_touch_index: int = -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = force_visible_on_desktop or OS.has_feature("mobile")
	_build_button_actions()
	resized.connect(queue_redraw)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		clear_all_touches()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_begin_touch(touch.index, touch.position)
		else:
			_end_touch(touch.index)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		_update_touch(drag.index, drag.position, drag.relative)


func clear_all_touches() -> void:
	if _touch_roles.is_empty() and _move_touch_index == -1:
		return
	_touch_roles.clear()
	_move_touch_index = -1
	_joystick_knob_offset = Vector2.ZERO
	InputRouter.release_all_virtual_actions()
	queue_redraw()


func _build_button_actions() -> void:
	_button_actions = {
		"fire": &"fire",
		"aim": &"aim",
		"jump": &"jump",
		"crouch": &"crouch",
		"sprint": &"sprint",
		"reload": &"reload",
		"switch_weapon": &"switch_weapon",
	}


func _get_ui_scale() -> float:
	if size.x <= 1.0 or size.y <= 1.0:
		return 1.0
	return clampf(minf(size.x / REFERENCE_WIDTH, size.y / REFERENCE_HEIGHT), MIN_UI_SCALE, MAX_UI_SCALE)


func _get_joystick_radius() -> float:
	return base_joystick_radius * _get_ui_scale()


func _get_joystick_center() -> Vector2:
	var r: float = _get_joystick_radius()
	var margin: float = 28.0 * _get_ui_scale()
	return Vector2(r + margin, size.y - r - margin)


func _get_button_diameter() -> float:
	return base_button_diameter * _get_ui_scale()


func _button_rect(button_name: String) -> Rect2:
	var s: float = _get_ui_scale()
	var d: float = _get_button_diameter()
	var w: float = size.x
	var h: float = size.y
	var positions: Dictionary = {
		"fire": Vector2(w - 116.0 * s, h - 188.0 * s),
		"aim": Vector2(w - 214.0 * s, h - 164.0 * s),
		"jump": Vector2(w - 116.0 * s, h - 286.0 * s),
		"crouch": Vector2(w - 214.0 * s, h - 262.0 * s),
		"sprint": Vector2(w - 312.0 * s, h - 164.0 * s),
		"reload": Vector2(w - 312.0 * s, h - 262.0 * s),
		"switch_weapon": Vector2(w - 116.0 * s, h - 384.0 * s),
	}
	return Rect2(positions[button_name], Vector2(d, d))


func _button_at(position: Vector2) -> String:
	for button_name: String in _button_actions:
		if _button_rect(button_name).has_point(position):
			return button_name
	return ""


func _begin_touch(index: int, position: Vector2) -> void:
	if _touch_roles.has(index):
		return
	var button_name: String = _button_at(position)
	if not button_name.is_empty():
		var action: StringName = _button_actions[button_name]
		_touch_roles[index] = {"type": "button", "action": action}
		InputRouter.set_virtual_action(action, true)
		queue_redraw()
		return

	if position.x < size.x * 0.45 and _move_touch_index == -1:
		_move_touch_index = index
		_touch_roles[index] = {"type": "move"}
		_update_joystick(position)
	else:
		_touch_roles[index] = {"type": "look"}


func _update_touch(index: int, position: Vector2, relative: Vector2) -> void:
	if not _touch_roles.has(index):
		return
	var role: Dictionary = _touch_roles[index]
	match str(role.get("type", "")):
		"move":
			if index == _move_touch_index:
				_update_joystick(position)
		"look":
			InputRouter.submit_virtual_look(relative)


func _end_touch(index: int) -> void:
	if not _touch_roles.has(index):
		return
	var role: Dictionary = _touch_roles[index]
	var role_type: String = str(role.get("type", ""))
	if role_type == "button":
		InputRouter.set_virtual_action(role["action"], false)
		queue_redraw()
	elif role_type == "move" and index == _move_touch_index:
		_move_touch_index = -1
		_clear_joystick()
	_touch_roles.erase(index)


func _update_joystick(position: Vector2) -> void:
	var center: Vector2 = _get_joystick_center()
	var radius: float = maxf(_get_joystick_radius(), 1.0)
	var axis: Vector2 = ((position - center) / radius).limit_length(1.0)
	_joystick_knob_offset = axis * (radius * 0.65)
	var x_strength: float = absf(axis.x)
	var y_strength: float = absf(axis.y)
	InputRouter.set_virtual_action(&"move_left", axis.x < -JOYSTICK_DEADZONE, x_strength)
	InputRouter.set_virtual_action(&"move_right", axis.x > JOYSTICK_DEADZONE, x_strength)
	InputRouter.set_virtual_action(&"move_forward", axis.y < -JOYSTICK_DEADZONE, y_strength)
	InputRouter.set_virtual_action(&"move_back", axis.y > JOYSTICK_DEADZONE, y_strength)
	queue_redraw()


func _clear_joystick() -> void:
	_joystick_knob_offset = Vector2.ZERO
	for action: StringName in [&"move_left", &"move_right", &"move_forward", &"move_back"]:
		InputRouter.set_virtual_action(action, false)
	queue_redraw()


func _draw() -> void:
	if not visible:
		return
	var s: float = _get_ui_scale()
	var radius: float = _get_joystick_radius()
	var center: Vector2 = _get_joystick_center()
	draw_circle(center, radius, Color(0.12, 0.16, 0.21, 0.34))
	draw_arc(center, radius, 0.0, TAU, 48, Color(0.75, 0.82, 0.92, 0.65), 2.0)
	draw_circle(center + _joystick_knob_offset, radius * 0.34, Color(0.85, 0.9, 0.96, 0.55))

	var d: float = _get_button_diameter()
	var labels: Dictionary = {
		"fire": "FIRE",
		"aim": "AIM",
		"jump": "JUMP",
		"crouch": "CROUCH",
		"sprint": "RUN",
		"reload": "RELOAD",
		"switch_weapon": "SWAP",
	}
	var font: Font = ThemeDB.fallback_font
	var font_size: int = maxi(9, roundi(12.0 * s))
	for button_name: String in labels:
		var rect: Rect2 = _button_rect(button_name)
		var active: bool = _is_button_active(button_name)
		draw_circle(
			rect.get_center(),
			d * 0.5,
			Color(0.3, 0.62, 0.82, 0.82) if active else Color(0.2, 0.28, 0.38, 0.62),
		)
		draw_arc(rect.get_center(), d * 0.5, 0.0, TAU, 32, Color(0.82, 0.88, 0.96, 0.8), 2.0)
		draw_string(
			font,
			rect.position + Vector2(3.0 * s, d * 0.56),
			labels[button_name],
			HORIZONTAL_ALIGNMENT_CENTER,
			d - 6.0 * s,
			font_size,
			Color.WHITE,
		)


func _is_button_active(button_name: String) -> bool:
	var action: StringName = _button_actions[button_name]
	return InputRouter.is_action_pressed(action)


func _exit_tree() -> void:
	if not _touch_roles.is_empty() or _move_touch_index != -1:
		clear_all_touches()
