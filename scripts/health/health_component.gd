class_name HealthComponent
extends Node
## Reusable health and death state component for both players and AI bots.
## Guarantees non-negative health, single death emission, and no damage/healing after death.

signal health_changed(current_health: float, max_health: float)
signal damaged(amount: float, attacker: Node, weapon_id: StringName, hit_region: StringName)
signal healed(amount: float)
signal died(attacker: Node, weapon_id: StringName, hit_region: StringName)

@export var max_health: float = 100.0
@export var allow_healing: bool = true

var current_health: float = 100.0
var is_dead: bool = false
var last_attacker: Node = null
var last_weapon_id: StringName = &""
var last_hit_region: StringName = &"torso"


func _ready() -> void:
	max_health = maxf(max_health, 1.0)
	current_health = max_health


func is_alive() -> bool:
	return not is_dead and current_health > 0.0


func apply_damage(
	amount: float,
	attacker: Node = null,
	weapon_id: StringName = &"",
	hit_region: StringName = &"torso",
) -> float:
	if is_dead or not is_finite(amount) or amount <= 0.0:
		return 0.0

	var prev_health: float = current_health
	current_health = maxf(current_health - amount, 0.0)
	var applied: float = prev_health - current_health
	if applied <= 0.0:
		return 0.0

	last_attacker = attacker
	last_weapon_id = weapon_id
	last_hit_region = hit_region
	damaged.emit(applied, attacker, weapon_id, hit_region)
	health_changed.emit(current_health, max_health)

	if current_health <= 0.0 and not is_dead:
		is_dead = true
		died.emit(attacker, weapon_id, hit_region)
	return applied


func heal(amount: float) -> float:
	if not allow_healing or is_dead or not is_finite(amount) or amount <= 0.0:
		return 0.0
	if current_health >= max_health:
		return 0.0

	var prev_health: float = current_health
	current_health = minf(current_health + amount, max_health)
	var restored: float = current_health - prev_health
	if restored > 0.0:
		healed.emit(restored)
		health_changed.emit(current_health, max_health)
	return restored


func reset_health() -> void:
	max_health = maxf(max_health, 1.0)
	current_health = max_health
	is_dead = false
	last_attacker = null
	last_weapon_id = &""
	last_hit_region = &"torso"
	health_changed.emit(current_health, max_health)
