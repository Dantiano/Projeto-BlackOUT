class_name DamageEvent
extends RefCounted
## Structured combat damage payload flowing from HitDetection/DamageCalculator to receivers and feedback.

var amount: float = 0.0
var raw_amount: float = 0.0
var distance: float = 0.0
var weapon_id: StringName = &""
var damage_type: DamageProfile.DamageType = DamageProfile.DamageType.BALLISTIC
var hit_region: StringName = &"torso"
var surface_type: StringName = &"generic"
var hit_position: Vector3 = Vector3.ZERO
var hit_normal: Vector3 = Vector3.UP
var attacker: Node = null
var target: Node = null
var source_name: String = ""
var target_hit: bool = false
var is_headshot: bool = false
var is_lethal: bool = false
