class_name ImpactManager
extends Node
## Pools lightweight surface impact effects (metal, concrete, wood, generic) to avoid GC spikes on Android.

const MAX_ACTIVE_EFFECTS: int = 16

@export var impact_scene: PackedScene
@export var max_effects: int = MAX_ACTIVE_EFFECTS

var _pool: Array[ImpactEffect] = []
var _next_index: int = 0
var last_surface_spawned: StringName = &""
var spawn_count: int = 0


func _ready() -> void:
	if impact_scene == null:
		impact_scene = load("res://scenes/effects/impact_effect.tscn") as PackedScene
	_preallocate_pool()


func spawn_impact(pos: Vector3, normal: Vector3, surface_type: StringName) -> ImpactEffect:
	if _pool.is_empty():
		_preallocate_pool()
	if _pool.is_empty():
		return null

	var fx: ImpactEffect = _pool[_next_index]
	_next_index = (_next_index + 1) % _pool.size()
	fx.activate(pos, normal, surface_type)
	last_surface_spawned = surface_type
	spawn_count += 1
	return fx


func clear_all_impacts() -> void:
	for fx: ImpactEffect in _pool:
		fx.deactivate()
	last_surface_spawned = &""


func get_active_count() -> int:
	var count: int = 0
	for fx: ImpactEffect in _pool:
		if fx.is_active():
			count += 1
	return count


func get_pool_size() -> int:
	return _pool.size()


func _preallocate_pool() -> void:
	if impact_scene == null or not _pool.is_empty():
		return
	var target_parent: Node = get_tree().current_scene if get_tree() != null and get_tree().current_scene != null else self
	for _i: int in range(maxi(max_effects, 1)):
		var inst: Node = impact_scene.instantiate()
		if inst is ImpactEffect:
			var fx := inst as ImpactEffect
			target_parent.add_child.call_deferred(fx)
			_pool.append(fx)
