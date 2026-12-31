extends Node
## Ground movement, acceleration, jump and physical crouch for the owning CharacterBody3D.

@export_group("Movement")
@export var walk_speed: float = 5.2
@export var sprint_speed: float = 8.0
@export var crouch_speed: float = 2.8
@export var ground_acceleration: float = 24.0
@export var ground_deceleration: float = 30.0
@export var air_acceleration: float = 7.0
@export var jump_velocity: float = 4.6

@export_group("Crouch")
@export var crouch_height: float = 1.12
@export var crouch_transition_speed: float = 7.0
@export var crouch_camera_height: float = 1.02

@onready var collision_node: CollisionShape3D = get_node("../CollisionShape3D") as CollisionShape3D
@onready var camera_pivot: Node3D = get_node("../CameraPivot") as Node3D

var standing_height: float = 1.8
var standing_camera_height: float = 1.62
var _capsule: CapsuleShape3D


func _ready() -> void:
	if collision_node == null or not collision_node.shape is CapsuleShape3D:
		push_error("MovementController requires a CapsuleShape3D at ../CollisionShape3D.")
		set_physics_process(false)
		return
	_capsule = collision_node.shape.duplicate() as CapsuleShape3D
	collision_node.shape = _capsule
	standing_height = maxf(_capsule.height, _capsule.radius * 2.0)
	_capsule.height = standing_height
	collision_node.position.y = standing_height * 0.5
	standing_camera_height = camera_pivot.position.y


func update_movement(body: CharacterBody3D, delta: float) -> void:
	if _capsule == null:
		return

	_update_crouch(body, delta)
	var input_vector: Vector2 = InputRouter.get_move_vector()
	var local_direction := Vector3(input_vector.x, 0.0, input_vector.y)
	var direction: Vector3 = (body.global_transform.basis * local_direction).normalized()
	var target_speed: float = get_target_speed()
	var target_velocity: Vector3 = direction * target_speed
	var horizontal := Vector3(body.velocity.x, 0.0, body.velocity.z)
	var acceleration: float = ground_acceleration if body.is_on_floor() else air_acceleration

	if direction.length_squared() > 0.0001:
		horizontal = horizontal.move_toward(target_velocity, acceleration * delta)
	else:
		horizontal = horizontal.move_toward(Vector3.ZERO, ground_deceleration * delta)

	body.velocity.x = horizontal.x
	body.velocity.z = horizontal.z

	var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	if body.is_on_floor():
		if body.velocity.y < 0.0:
			body.velocity.y = -0.5
			if InputRouter.is_action_just_pressed(&"jump") and not _is_crouch_requested():
				body.velocity.y = jump_velocity
	else:
		body.velocity.y -= gravity * delta

	body.move_and_slide()


func get_target_speed() -> float:
	if _is_crouch_requested():
		return crouch_speed
	if InputRouter.is_action_pressed(&"sprint"):
		return sprint_speed
	return walk_speed


func _is_crouch_requested() -> bool:
	return InputRouter.is_action_pressed(&"crouch")


func _update_crouch(body: CharacterBody3D, delta: float) -> void:
	var wants_crouch: bool = _is_crouch_requested()
	if not wants_crouch and _capsule.height < standing_height - 0.01:
		wants_crouch = not _can_stand(body)

	var target_height: float = crouch_height if wants_crouch else standing_height
	target_height = clampf(target_height, _capsule.radius * 2.0, standing_height)
	_capsule.height = move_toward(_capsule.height, target_height, crouch_transition_speed * delta)
	collision_node.position.y = _capsule.height * 0.5
	var target_camera_y: float = crouch_camera_height if wants_crouch else standing_camera_height
	camera_pivot.position.y = move_toward(camera_pivot.position.y, target_camera_y, crouch_transition_speed * delta)


func _can_stand(body: CharacterBody3D) -> bool:
	var test_shape := CapsuleShape3D.new()
	test_shape.radius = _capsule.radius
	test_shape.height = standing_height
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = test_shape
	query.transform = body.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, standing_height * 0.5, 0.0))
	query.collision_mask = body.collision_mask
	query.exclude = [body.get_rid()]
	return body.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
