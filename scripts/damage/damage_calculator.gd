class_name DamageCalculator
extends RefCounted
## Stateless lightweight damage calculator using DamageProfile resources.

static func calculate(
	profile: DamageProfile,
	hit_result: HitResult,
	weapon_id: StringName,
	attacker: Node = null,
) -> DamageEvent:
	var event := DamageEvent.new()
	event.weapon_id = weapon_id
	event.attacker = attacker
	event.source_name = attacker.name if attacker != null else "Unknown"

	if hit_result != null:
		event.distance = maxf(hit_result.distance, 0.0)
		event.hit_region = hit_result.hit_region
		event.surface_type = hit_result.surface_type
		event.hit_position = hit_result.position
		event.hit_normal = hit_result.normal
		event.target_hit = hit_result.is_valid_target
		event.is_headshot = (hit_result.is_valid_target and hit_result.hit_region == &"head")

	if profile == null:
		return event

	event.damage_type = profile.damage_type
	var base: float = clampf(profile.base_damage, 0.0, maxf(profile.max_damage, profile.base_damage))
	var dist_mult: float = profile.get_distance_multiplier(event.distance)
	var region_mult: float = profile.get_region_multiplier(event.hit_region)
	var raw: float = maxf(base * dist_mult * region_mult, 0.0)
	if not is_finite(raw):
		raw = 0.0

	var max_possible: float = maxf(profile.max_damage, profile.base_damage) * maxf(
		maxf(profile.head_multiplier, profile.torso_multiplier),
		maxf(profile.arms_multiplier, profile.legs_multiplier),
	)
	event.raw_amount = raw
	event.amount = clampf(raw, 0.0, maxf(max_possible, 0.0))
	return event
