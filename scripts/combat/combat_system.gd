class_name CombatSystem
extends Node
## Modular combat coordinator mounted on Player (or reusable by AI entities).
## Connects WeaponController.weapon_fired -> WeaponFireController without duplicating firing logic.

@export var weapon_controller_path: NodePath = ^"../WeaponController"
@export var aim_camera_path: NodePath = ^"../CameraPivot/Camera3D"
@export var health_component_path: NodePath = ^"../HealthComponent"

@onready var weapon_fire_controller: WeaponFireController = get_node_or_null(^"WeaponFireController") as WeaponFireController
@onready var hit_detection: HitDetection = get_node_or_null(^"HitDetection") as HitDetection
@onready var impact_manager: ImpactManager = get_node_or_null(^"ImpactManager") as ImpactManager
@onready var hit_feedback: HitFeedback = get_node_or_null(^"HitFeedback") as HitFeedback
@onready var combat_events: CombatEvents = get_node_or_null(^"CombatEvents") as CombatEvents

var last_damage_event: DamageEvent
var _owner_entity: Node
var _weapon_controller: Node
var _aim_camera: Camera3D
var _health_component: HealthComponent
var _exclude_rids: Array[RID] = []


func _ready() -> void:
	_owner_entity = get_parent()
	_weapon_controller = get_node_or_null(weapon_controller_path)
	_aim_camera = get_node_or_null(aim_camera_path) as Camera3D
	_health_component = get_node_or_null(health_component_path) as HealthComponent
	_cache_exclude_rids()

	if _weapon_controller != null and _weapon_controller.has_signal(&"weapon_fired"):
		if not _weapon_controller.weapon_fired.is_connected(_on_weapon_fired):
			_weapon_controller.weapon_fired.connect(_on_weapon_fired)

	if _health_component != null:
		if not _health_component.damaged.is_connected(_on_owner_damaged):
			_health_component.damaged.connect(_on_owner_damaged)
		if not _health_component.died.is_connected(_on_owner_died):
			_health_component.died.connect(_on_owner_died)


func _exit_tree() -> void:
	if _weapon_controller != null and _weapon_controller.has_signal(&"weapon_fired"):
		if _weapon_controller.weapon_fired.is_connected(_on_weapon_fired):
			_weapon_controller.weapon_fired.disconnect(_on_weapon_fired)
	if _health_component != null:
		if _health_component.damaged.is_connected(_on_owner_damaged):
			_health_component.damaged.disconnect(_on_owner_damaged)
		if _health_component.died.is_connected(_on_owner_died):
			_health_component.died.disconnect(_on_owner_died)


func request_shot_from_camera(weapon_data: WeaponData) -> DamageEvent:
	if weapon_fire_controller == null or weapon_data == null:
		return DamageEvent.new()
	if _health_component != null and not _health_component.is_alive():
		return DamageEvent.new()
	var origin: Vector3 = _aim_camera.global_position if _aim_camera != null else (_owner_entity as Node3D).global_position
	var direction: Vector3 = (-_aim_camera.global_transform.basis.z) if _aim_camera != null else Vector3.FORWARD
	var world: World3D = _aim_camera.get_world_3d() if _aim_camera != null else null
	last_damage_event = weapon_fire_controller.fire_hitscan(origin, direction, weapon_data, _owner_entity, _exclude_rids, world)
	return last_damage_event


func reset_combat_state() -> void:
	last_damage_event = null
	if hit_feedback != null:
		hit_feedback.reset_feedback()
	if impact_manager != null:
		impact_manager.clear_all_impacts()


func _on_weapon_fired(weapon_data: Resource, _ammo_in_mag: int, _reserve_ammo: int) -> void:
	if weapon_data is WeaponData:
		request_shot_from_camera(weapon_data as WeaponData)


func _on_owner_damaged(amount: float, _attacker: Node, _weapon_id: StringName, hit_region: StringName) -> void:
	if hit_feedback != null:
		hit_feedback.notify_damage_taken(amount, hit_region)


func _on_owner_died(_attacker: Node, _weapon_id: StringName, _hit_region: StringName) -> void:
	if _weapon_controller != null and _weapon_controller.has_method("holster_weapon"):
		_weapon_controller.call("holster_weapon")


func _cache_exclude_rids() -> void:
	_exclude_rids.clear()
	if _owner_entity == null:
		return
	_collect_collision_rids(_owner_entity)


func _collect_collision_rids(node: Node) -> void:
	if node is CollisionObject3D:
		_exclude_rids.append((node as CollisionObject3D).get_rid())
	for child: Node in node.get_children():
		_collect_collision_rids(child)
