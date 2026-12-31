class_name HitDetection
extends Node
## Reusable hitscan detector with a pre-allocated PhysicsRayQueryParameters3D (zero per-shot allocation).
## Default mask checks world geometry (layer 1) and anatomical HitboxAreas (layer 4 -> bit 8).

const DEFAULT_HITSCAN_MASK: int = 1 | 8

@export var hitscan_collision_mask: int = DEFAULT_HITSCAN_MASK

var _ray_query: PhysicsRayQueryParameters3D


func _ready() -> void:
	_ray_query = PhysicsRayQueryParameters3D.new()
	_ray_query.collide_with_bodies = true
	_ray_query.collide_with_areas = true
	_ray_query.hit_from_inside = false
	_ray_query.collision_mask = hitscan_collision_mask


func perform_hitscan(
	origin: Vector3,
	direction: Vector3,
	max_range: float,
	exclude_rids: Array[RID],
	world: World3D = null,
) -> HitResult:
	var result := HitResult.new()
	if direction.length_squared() < 0.00001 or max_range <= 0.0:
		return result

	var resolved_world: World3D = world
	if resolved_world == null and get_viewport() != null:
		resolved_world = get_viewport().find_world_3d()
	if resolved_world == null:
		return result

	if _ray_query == null:
		_ray_query = PhysicsRayQueryParameters3D.new()
		_ray_query.collide_with_bodies = true
		_ray_query.collide_with_areas = true
		_ray_query.hit_from_inside = false

	var dir_norm: Vector3 = direction.normalized()
	_ray_query.from = origin
	_ray_query.to = origin + dir_norm * max_range
	_ray_query.collision_mask = hitscan_collision_mask
	_ray_query.exclude = exclude_rids

	var hit_dict: Dictionary = resolved_world.direct_space_state.intersect_ray(_ray_query)
	if hit_dict.is_empty():
		return result

	var collider: Object = hit_dict.get("collider", null)
	result.hit = true
	result.collider = collider
	result.position = hit_dict.get("position", origin)
	result.normal = hit_dict.get("normal", Vector3.UP)
	result.distance = origin.distance_to(result.position)
	result.surface_type = _resolve_surface_type(collider)

	if collider is HitboxArea:
		var hitbox := collider as HitboxArea
		result.hit_region = hitbox.hit_region
		result.damage_receiver = hitbox.get_damage_receiver()
		result.is_valid_target = result.damage_receiver != null
	elif collider is Node:
		var receiver: Node = (collider as Node).get_node_or_null(^"DamageReceiver")
		if receiver != null:
			result.damage_receiver = receiver
			result.hit_region = &"torso"
			result.is_valid_target = true

	return result


func _resolve_surface_type(collider: Object) -> StringName:
	if collider == null:
		return &"generic"
	if collider is HitboxArea:
		var hb_surface: StringName = (collider as HitboxArea).surface_type
		if hb_surface != &"generic":
			return hb_surface
	if collider.has_meta(&"surface_type"):
		return StringName(str(collider.get_meta(&"surface_type")))
	if collider is Node:
		var node := collider as Node
		if node.is_in_group(&"surface_metal"):
			return &"metal"
		if node.is_in_group(&"surface_concrete"):
			return &"concrete"
		if node.is_in_group(&"surface_wood"):
			return &"wood"
	return &"generic"
