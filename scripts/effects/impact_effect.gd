class_name ImpactEffect
extends Node3D
## Reusable placeholder surface impact marker pooled by ImpactManager.

const SURFACE_COLORS: Dictionary = {
	&"metal": Color(1.0, 0.85, 0.42, 1.0),
	&"concrete": Color(0.76, 0.74, 0.70, 1.0),
	&"wood": Color(0.62, 0.42, 0.24, 1.0),
	&"generic": Color(0.85, 0.90, 0.96, 1.0),
}

@export var default_lifetime: float = 0.45

@onready var mesh_instance: MeshInstance3D = get_node_or_null(^"Mesh") as MeshInstance3D

var _timer: float = 0.0
var _active: bool = false
var _material: StandardMaterial3D


func _ready() -> void:
	visible = false
	if mesh_instance != null:
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh_instance.material_override = _material


func activate(pos: Vector3, normal: Vector3, surface_type: StringName, lifetime: float = default_lifetime) -> void:
	global_position = pos + normal * 0.012
	var safe_normal: Vector3 = normal.normalized() if normal.length_squared() > 0.0001 else Vector3.UP
	var up_ref: Vector3 = Vector3.FORWARD if absf(safe_normal.dot(Vector3.UP)) > 0.95 else Vector3.UP
	look_at(global_position + safe_normal, up_ref)
	if _material != null:
		_material.albedo_color = SURFACE_COLORS.get(surface_type, SURFACE_COLORS[&"generic"])
	_timer = maxf(lifetime, 0.05)
	_active = true
	visible = true


func deactivate() -> void:
	_active = false
	_timer = 0.0
	visible = false


func is_active() -> bool:
	return _active


func _process(delta: float) -> void:
	if not _active:
		return
	_timer -= delta
	if _timer <= 0.0:
		deactivate()
