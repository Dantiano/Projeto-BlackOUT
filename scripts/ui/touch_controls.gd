extends Control
## Lightweight multi-touch overlay. All gameplay input is routed through InputRouter.

@export var force_visible_on_desktop: bool = false
@export var joystick_radius: float = 88.0

const JOYSTICK_DEADZONE: float = 0.16
const BUTTON_DIAMETER: float = 76.0

var _touch_roles: Dictionary = {}
var _button_actions: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = force_visible_on_desktop or OS.has_feature("mobile")
	_build_button_actions()
	queue_redraw()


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


func _build_button_actions() -> void:
	_button_actions = {
		"fire": &"fire",
		"aim": &"aim",
		"jump": &"jump",
		"crouch": &"crouch",
		"sprint": &"sprint",
	}


func _begin_touch(index: int, position: Vector2) -> void:
	var button_name: String = _button_at(position)
	if not button_name.is_empty():
		var action: StringName = _button_actions[button_name]
		_touch_roles[index] = {"type": "button", "action": action}
		InputRouter.set_virtual_action(action, true)
		return

	if position.x < size.x * 0.48:
		_touch_roles[index] = {"type": "move"}
		_update_joystick(position)
	else:
		_touch_roles[index] = {"type": "look"}


func _update_touch(index: int, position: Vector2, relative: Vector2) -> void:
	if not _touch_roles.has(index):
		return
	var role: Dictionary = _touch_roles[index]
	match role.get("type", ""):
		"move":
			_update_joystick(position)
		"look":
			InputRouter.submit_virtual_look(relative)


func _end_touch(index: int) -> void:
	if not _touch_roles.has(index):
		return
	var role: Dictionary = _touch_roles[index]
	if role.get("type", "") == "button":
		InputRouter.set_virtual_action(role["action"], false)
	elif role.get("type", "") == "move":
		_clear_joystick()
	_touch_roles.erase(index)


func _update_joystick(position: Vector2) -> void:
	var center := Vector2(joystick_radius + 28.0, size.y - joystick_radius - 28.0)
	var axis: Vector2 = ((position - center) / joystick_radius).limit_length(1.0)
	var x_strength: float = absf(axis.x)
	var y_strength: float = absf(axis.y)
	InputRouter.set_virtual_action(&"move_left", axis.x < -JOYSTICK_DEADZONE, x_strength)
	InputRouter.set_virtual_action(&"move_right", axis.x > JOYSTICK_DEADZONE, x_strength)
	InputRouter.set_virtual_action(&"move_forward", axis.y < -JOYSTICK_DEADZONE, y_strength)
	InputRouter.set_virtual_action(&"move_back", axis.y > JOYSTICK_DEADZONE, y_strength)
	queue_redraw()


func _clear_joystick() -> void:
	for action: StringName in [&"move_left", &"move_right", &"move_forward", &"move_back"]:
		InputRouter.set_virtual_action(action, false)
	queue_redraw()


func _button_at(position: Vector2) -> String:
	var w: float = size.x
	var h: float = size.y
	var buttons: Dictionary = {
		"fire": Rect2(Vector2(w - 116.0, h - 188.0), Vector2(BUTTON_DIAMETER, BUTTON_DIAMETER)),
		"aim": Rect2(Vector2(w - 218.0, h - 166.0), Vector2(BUTTON_DIAMETER, BUTTON_DIAMETER)),
		"jump": Rect2(Vector2(w - 118.0, h - 292.0), Vector2(BUTTON_DIAMETER, BUTTON_DIAMETER)),
		"crouch": Rect2(Vector2(w - 220.0, h - 270.0), Vector2(BUTTON_DIAMETER, BUTTON_DIAMETER)),
		"sprint": Rect2(Vector2(w - 320.0, h - 170.0), Vector2(BUTTON_DIAMETER, BUTTON_DIAMETER)),
	}
	for name: String in buttons:
		if buttons[name].has_point(position):
			return name
	return ""


func _draw() -> void:
	if not visible:
		return
	var center := Vector2(joystick_radius + 28.0, size.y - joystick_radius - 28.0)
	draw_circle(center, joystick_radius, Color(0.12, 0.16, 0.21, 0.34))
	draw_arc(center, joystick_radius, 0.0, TAU, 48, Color(0.75, 0.82, 0.92, 0.65), 2.0)
	var labels: Dictionary = {"fire":"FIRE", "aim":"AIM", "jump":"JUMP", "crouch":"CROUCH", "sprint":"RUN"}
	for name: String in labels:
		var rect: Rect2 = _button_rect(name)
		var active: bool = _is_button_active(name)
		draw_circle(rect.get_center(), BUTTON_DIAMETER * 0.5, Color(0.2, 0.28, 0.38, 0.62) if not active else Color(0.3, 0.62, 0.82, 0.82))
		draw_arc(rect.get_center(), BUTTON_DIAMETER * 0.5, 0.0, TAU, 32, Color(0.82, 0.88, 0.96, 0.8), 2.0)
		var font: Font = ThemeDB.fallback_font
		draw_string(font, rect.position + Vector2(8.0, BUTTON_DIAMETER * 0.56), labels[name], HORIZONTAL_ALIGNMENT_CENTER, BUTTON_DIAMETER - 16.0, 13, Color.WHITE)


func _button_rect(name: String) -> Rect2:
	var w: float = size.x
	var h: float = size.y
	var positions: Dictionary = {
		"fire": Vector2(w - 116.0, h - 188.0),
		"aim": Vector2(w - 218.0, h - 166.0),
		"jump": Vector2(w - 118.0, h - 292.0),
		"crouch": Vector2(w - 220.0, h - 270.0),
		"sprint": Vector2(w - 320.0, h - 170.0),
	}
	return Rect2(positions[name], Vector2(BUTTON_DIAMETER, BUTTON_DIAMETER))


func _is_button_active(name: String) -> bool:
	var action: StringName = _button_actions[name]
	return InputRouter.is_action_pressed(action)


func _exit_tree() -> void:
	InputRouter.release_all_virtual_actions()
