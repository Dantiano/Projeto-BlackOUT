extends Control
## Lightweight crosshair and hitmarker / kill-confirm overlay for combat testing (not final HUD).

@export var hit_feedback_path: NodePath = ^"../Player/CombatSystem/HitFeedback"

var _hit_feedback: HitFeedback


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hit_feedback = get_node_or_null(hit_feedback_path) as HitFeedback


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var ret_col := Color(0.9, 0.96, 1.0, 0.8)
	draw_line(c + Vector2(-9, 0), c + Vector2(-3, 0), ret_col, 1.8)
	draw_line(c + Vector2(3, 0), c + Vector2(9, 0), ret_col, 1.8)
	draw_line(c + Vector2(0, -9), c + Vector2(0, -3), ret_col, 1.8)
	draw_line(c + Vector2(0, 3), c + Vector2(0, 9), ret_col, 1.8)

	if _hit_feedback != null and _hit_feedback.hitmarker_timer > 0.0:
		var marker_col := Color(1.0, 0.25, 0.22, 0.95) if _hit_feedback.last_hit_was_kill else (
			Color(1.0, 0.84, 0.2, 0.95) if _hit_feedback.last_hit_was_headshot else Color(1.0, 1.0, 1.0, 0.9)
		)
		draw_line(c + Vector2(-10, -10), c + Vector2(-4, -4), marker_col, 2.2)
		draw_line(c + Vector2(10, -10), c + Vector2(4, -4), marker_col, 2.2)
		draw_line(c + Vector2(-10, 10), c + Vector2(-4, 4), marker_col, 2.2)
		draw_line(c + Vector2(10, 10), c + Vector2(4, 4), marker_col, 2.2)
