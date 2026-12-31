class_name CombatDummy
extends CharacterBody3D
## Test target entity (placeholder bot fixture) with HealthComponent, DamageReceiver,
## and anatomical HitboxAreas (head, torso, arms, legs). Prepares Phase 05 AI integration.

@onready var health_component: HealthComponent = get_node_or_null(^"HealthComponent") as HealthComponent
@onready var damage_receiver: DamageReceiver = get_node_or_null(^"DamageReceiver") as DamageReceiver
@onready var visual_root: Node3D = get_node_or_null(^"Visual") as Node3D

var death_count: int = 0
var _hitboxes: Array[HitboxArea] = []


func _ready() -> void:
	for child: Node in get_children():
		if child is HitboxArea:
			_hitboxes.append(child as HitboxArea)
	if health_component != null:
		health_component.died.connect(_on_died)


func reset_dummy() -> void:
	death_count = 0
	if health_component != null:
		health_component.reset_health()
	if visual_root != null:
		visual_root.rotation_degrees = Vector3.ZERO
	for hb: HitboxArea in _hitboxes:
		hb.set_deferred(&"monitorable", true)
		hb.set_deferred(&"monitoring", true)


func _on_died(_attacker: Node, _weapon_id: StringName, _hit_region: StringName) -> void:
	death_count += 1
	# Simple placeholder collapse pose indicating elimination
	if visual_root != null:
		visual_root.rotation_degrees = Vector3(-82.0, 0.0, 0.0)
	for hb: HitboxArea in _hitboxes:
		hb.set_deferred(&"monitorable", false)
		hb.set_deferred(&"monitoring", false)
