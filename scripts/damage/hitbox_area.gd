class_name HitboxArea
extends Area3D
## Anatomical collision region (head, torso, arms, legs) linked to a DamageReceiver.

@export var hit_region: StringName = &"torso"
@export var surface_type: StringName = &"generic"
@export var damage_receiver_path: NodePath = ^"../DamageReceiver"


func get_damage_receiver() -> Node:
	return get_node_or_null(damage_receiver_path)
