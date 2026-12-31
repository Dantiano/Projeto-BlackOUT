class_name HitResult
extends RefCounted
## Output of a HitDetection query (hitscan now, extensible for projectiles/explosives later).

var hit: bool = false
var collider: Object = null
var position: Vector3 = Vector3.ZERO
var normal: Vector3 = Vector3.UP
var distance: float = 0.0
var hit_region: StringName = &"torso"
var surface_type: StringName = &"generic"
var damage_receiver: Node = null
var is_valid_target: bool = false
