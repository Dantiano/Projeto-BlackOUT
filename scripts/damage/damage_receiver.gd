class_name DamageReceiver
extends Node
## Validates incoming DamageEvents and applies them to the entity's HealthComponent.

signal damage_received(event: DamageEvent)

@export var health_component_path: NodePath = ^"../HealthComponent"
@export var allow_self_damage: bool = false
@export var entity_name: String = "Entity"

var _health_component: HealthComponent


func _ready() -> void:
	_health_component = get_node_or_null(health_component_path) as HealthComponent


func get_health_component() -> HealthComponent:
	if _health_component == null:
		_health_component = get_node_or_null(health_component_path) as HealthComponent
	return _health_component


func can_receive_damage(attacker: Node = null) -> bool:
	var hc: HealthComponent = get_health_component()
	if hc == null or not hc.is_alive():
		return false
	if not allow_self_damage and attacker != null and attacker == get_parent():
		return false
	return true


func receive_damage(event: DamageEvent) -> float:
	if event == null or not is_finite(event.amount) or event.amount <= 0.0:
		return 0.0
	if not can_receive_damage(event.attacker):
		return 0.0

	var hc: HealthComponent = get_health_component()
	var was_alive: bool = hc.is_alive()
	var applied: float = hc.apply_damage(event.amount, event.attacker, event.weapon_id, event.hit_region)
	if applied <= 0.0:
		return 0.0

	event.amount = applied
	event.target = get_parent()
	event.target_hit = true
	event.is_headshot = (event.hit_region == &"head")
	event.is_lethal = was_alive and hc.is_dead
	damage_received.emit(event)
	return applied
