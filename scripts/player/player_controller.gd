extends CharacterBody3D
## Player root: owns the physical body and coordinates local gameplay components.

@export var movement_controller_path: NodePath = ^"MovementController"
@export var camera_controller_path: NodePath = ^"CameraPivot"
@export var weapon_controller_path: NodePath = ^"WeaponController"

@onready var movement_controller: Node = get_node_or_null(movement_controller_path)
@onready var camera_controller: Node3D = get_node_or_null(camera_controller_path) as Node3D
@onready var weapon_controller: Node = get_node_or_null(weapon_controller_path)


func _ready() -> void:
	if movement_controller == null:
		push_error("PlayerController: MovementController node is missing.")
	if camera_controller == null:
		push_error("PlayerController: CameraPivot node is missing.")
	if weapon_controller == null:
		push_warning("PlayerController: WeaponController node is not mounted.")
	floor_snap_length = 0.25
	floor_max_angle = deg_to_rad(48.0)


func _physics_process(delta: float) -> void:
	if camera_controller != null and camera_controller.has_method("update_camera"):
		camera_controller.call("update_camera", self, delta)
	if movement_controller != null and movement_controller.has_method("update_movement"):
		movement_controller.call("update_movement", self, delta)


func reset_state(spawn_transform: Transform3D) -> void:
	global_transform = spawn_transform
	velocity = Vector3.ZERO
	if movement_controller != null and movement_controller.has_method("reset_state"):
		movement_controller.call("reset_state")
	if camera_controller != null and camera_controller.has_method("reset_look"):
		camera_controller.call("reset_look")
	if weapon_controller != null and weapon_controller.has_method("reset_state"):
		weapon_controller.call("reset_state", true)
