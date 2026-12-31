class_name DamageProfile
extends Resource
## Data-driven damage configuration linked from WeaponData.
## All combat damage numbers live in .tres resources, never hardcoded inside scripts.

enum DamageType {
	BALLISTIC,
	EXPLOSIVE,
	MELEE,
}

@export_group("Base Damage (Prototype Defaults)")
@export var damage_type: DamageType = DamageType.BALLISTIC
@export var base_damage: float = 25.0
@export var min_damage: float = 12.0
@export var max_damage: float = 25.0

@export_group("Hit Region Multipliers")
@export var head_multiplier: float = 2.0
@export var torso_multiplier: float = 1.0
@export var arms_multiplier: float = 0.75
@export var legs_multiplier: float = 0.75

@export_group("Distance Falloff")
@export var max_damage_distance: float = 12.0
@export var falloff_start_distance: float = 12.0
@export var min_damage_distance: float = 45.0
@export var max_range: float = 120.0


func get_region_multiplier(region: StringName) -> float:
	match region:
		&"head":
			return maxf(head_multiplier, 0.0)
		&"torso":
			return maxf(torso_multiplier, 0.0)
		&"arms":
			return maxf(arms_multiplier, 0.0)
		&"legs":
			return maxf(legs_multiplier, 0.0)
		_:
			return maxf(torso_multiplier, 0.0)


func get_distance_multiplier(distance: float) -> float:
	if not is_finite(distance) or distance <= 0.0:
		return 1.0
	var safe_base: float = maxf(base_damage, 0.001)
	var min_ratio: float = clampf(min_damage / safe_base, 0.0, 1.0)
	var start_dist: float = maxf(maxf(max_damage_distance, falloff_start_distance), 0.0)
	var end_dist: float = maxf(min_damage_distance, start_dist)
	if distance <= start_dist or is_equal_approx(start_dist, end_dist):
		return 1.0 if distance <= start_dist else min_ratio
	if distance >= end_dist:
		return min_ratio
	var t: float = clampf((distance - start_dist) / (end_dist - start_dist), 0.0, 1.0)
	return lerpf(1.0, min_ratio, t)
