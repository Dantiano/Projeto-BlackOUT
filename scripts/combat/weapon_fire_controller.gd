class_name WeaponFireController
extends Node
## Executes weapon fire through the shared hitscan -> damage -> receiver -> feedback pipeline.
## Controller-agnostic: can be driven by human WeaponController OR future Phase 05 AI bots.

@export var hit_detection_path: NodePath = ^"../HitDetection"
@export var impact_manager_path: NodePath = ^"../ImpactManager"
@export var hit_feedback_path: NodePath = ^"../HitFeedback"
@export var combat_events_path: NodePath = ^"../CombatEvents"

var _hit_detection: HitDetection
var _impact_manager: ImpactManager
var _hit_feedback: HitFeedback
var _combat_events: CombatEvents


func _ready() -> void:
	_resolve_dependencies()


func fire_hitscan(
	origin: Vector3,
	direction: Vector3,
	weapon_data: WeaponData,
	attacker: Node,
	exclude_rids: Array[RID],
	world: World3D = null,
) -> DamageEvent:
	_resolve_dependencies()
	if weapon_data == null:
		return DamageEvent.new()

	if _hit_feedback != null:
		_hit_feedback.play_shot(weapon_data.weapon_id)

	var profile: DamageProfile = weapon_data.damage_profile
	var max_range: float = profile.max_range if profile != null else 120.0
	var hit_result: HitResult = HitResult.new()
	if _hit_detection != null:
		hit_result = _hit_detection.perform_hitscan(origin, direction, max_range, exclude_rids, world)

	var event: DamageEvent = DamageCalculator.calculate(profile, hit_result, weapon_data.weapon_id, attacker)

	if hit_result.hit:
		if _impact_manager != null and not hit_result.is_valid_target:
			_impact_manager.spawn_impact(hit_result.position, hit_result.normal, hit_result.surface_type)

		if hit_result.is_valid_target and hit_result.damage_receiver != null:
			var receiver := hit_result.damage_receiver as DamageReceiver
			if receiver != null:
				var applied: float = receiver.receive_damage(event)
				if applied > 0.0:
					if _hit_feedback != null:
						_hit_feedback.notify_hit(event)
					if _combat_events != null:
						_combat_events.target_hit.emit(event)
						if event.is_lethal:
							_combat_events.target_eliminated.emit(event)

	if _combat_events != null:
		_combat_events.shot_processed.emit(event)
	return event


func _resolve_dependencies() -> void:
	if _hit_detection == null:
		_hit_detection = get_node_or_null(hit_detection_path) as HitDetection
	if _impact_manager == null:
		_impact_manager = get_node_or_null(impact_manager_path) as ImpactManager
	if _hit_feedback == null:
		_hit_feedback = get_node_or_null(hit_feedback_path) as HitFeedback
	if _combat_events == null:
		_combat_events = get_node_or_null(combat_events_path) as CombatEvents
