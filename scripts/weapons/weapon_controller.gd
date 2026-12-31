class_name WeaponController
extends Node
## Manages player weapon loadout, state machine, ammo, cadence, reload, switching,
## and InputRouter integration. Damage and hit detection are intentionally deferred to Phase 04.

enum WeaponState {
	HOLSTERED,
	EQUIPPING,
	IDLE,
	FIRING,
	RELOADING,
	SWITCHING,
	UNEQUIPPING,
}

signal weapon_state_changed(new_state: WeaponState, previous_state: WeaponState)
signal weapon_equipped(weapon_data: WeaponData, slot_index: int)
signal weapon_fired(weapon_data: WeaponData, ammo_in_mag: int, reserve_ammo: int)
signal ammo_changed(weapon_id: StringName, ammo_in_mag: int, reserve_ammo: int)
signal reload_started(weapon_data: WeaponData, duration: float)
signal reload_finished(weapon_data: WeaponData, ammo_in_mag: int, reserve_ammo: int)
signal weapon_switch_started(from_weapon: WeaponData, to_weapon: WeaponData)

@export var weapon_loadout: Array[WeaponData] = []
@export var viewmodel_path: NodePath = ^"../CameraPivot/Camera3D/ViewmodelRoot"
@export var movement_controller_path: NodePath = ^"../MovementController"
@export var camera_controller_path: NodePath = ^"../CameraPivot"
@export var health_component_path: NodePath = ^"../HealthComponent"

var current_state: WeaponState = WeaponState.HOLSTERED
var previous_state: WeaponState = WeaponState.HOLSTERED
var current_slot: int = -1

var _states: Array[WeaponRuntimeState] = []
var _fire_cooldown: float = 0.0
var _transition_timer: float = 0.0
var _pending_slot: int = -1
var _semi_trigger_held: bool = false
var _viewmodel: ViewmodelController
var _movement_controller: Node
var _camera_controller: Node3D
var _health_component: HealthComponent
var _owner_body: CharacterBody3D


func _ready() -> void:
	_owner_body = get_parent() as CharacterBody3D
	_viewmodel = get_node_or_null(viewmodel_path) as ViewmodelController
	_movement_controller = get_node_or_null(movement_controller_path)
	_camera_controller = get_node_or_null(camera_controller_path) as Node3D
	_health_component = get_node_or_null(health_component_path) as HealthComponent

	_rebuild_runtime_states()
	if not _states.is_empty():
		equip_slot(0, true)


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	if GameManager.current_state == GameManager.GameState.PAUSED:
		return

	_update_timers(delta)
	_poll_inputs()
	_update_viewmodel(delta)


func get_current_weapon_data() -> WeaponData:
	if current_slot < 0 or current_slot >= _states.size():
		return null
	return _states[current_slot].data


func get_current_runtime_state() -> WeaponRuntimeState:
	if current_slot < 0 or current_slot >= _states.size():
		return null
	return _states[current_slot]


func get_ammo_in_mag() -> int:
	var rt: WeaponRuntimeState = get_current_runtime_state()
	return rt.ammo_in_mag if rt != null else 0


func get_reserve_ammo() -> int:
	var rt: WeaponRuntimeState = get_current_runtime_state()
	return rt.reserve_ammo if rt != null else 0


func get_slot_count() -> int:
	return _states.size()


func get_state_name(state: WeaponState = current_state) -> String:
	var names: PackedStringArray = PackedStringArray([
		"HOLSTERED",
		"EQUIPPING",
		"IDLE",
		"FIRING",
		"RELOADING",
		"SWITCHING",
		"UNEQUIPPING",
	])
	var idx: int = int(state)
	if idx >= 0 and idx < names.size():
		return names[idx]
	return "UNKNOWN"


func equip_slot(slot_index: int, instant: bool = false) -> bool:
	if not instant and not _is_owner_alive():
		return false
	if slot_index < 0 or slot_index >= _states.size():
		return false
	if current_state == WeaponState.EQUIPPING or current_state == WeaponState.SWITCHING or current_state == WeaponState.UNEQUIPPING:
		return false
	if slot_index == current_slot and current_state != WeaponState.HOLSTERED:
		return false

	_fire_cooldown = 0.0
	_semi_trigger_held = false
	var target_state: WeaponRuntimeState = _states[slot_index]
	var target_data: WeaponData = target_state.data
	if instant or current_slot == -1:
		current_slot = slot_index
		_apply_equipped_weapon(target_data)
		if instant:
			_set_state(WeaponState.IDLE)
			if _viewmodel != null:
				_viewmodel.reset_visual_state()
				_viewmodel.play_idle()
		else:
			_transition_timer = maxf(target_data.equip_time, 0.01)
			_set_state(WeaponState.EQUIPPING)
			if _viewmodel != null:
				_viewmodel.play_equip()
		return true

	# Begin smooth switch: unequip current weapon first, then equip target slot.
	_pending_slot = slot_index
	var current_data: WeaponData = get_current_weapon_data()
	_transition_timer = maxf(current_data.unequip_time if current_data != null else 0.18, 0.01)
	_set_state(WeaponState.SWITCHING)
	weapon_switch_started.emit(current_data, target_data)
	if _viewmodel != null:
		_viewmodel.play_unequip()
	return true


func switch_weapon() -> bool:
	if _states.size() < 2:
		return false
	var next_slot: int = (current_slot + 1) % _states.size()
	return equip_slot(next_slot, false)


func holster_weapon() -> bool:
	if current_slot == -1 or current_state == WeaponState.HOLSTERED or current_state == WeaponState.UNEQUIPPING:
		return false
	if current_state == WeaponState.SWITCHING or current_state == WeaponState.EQUIPPING:
		return false
	var current_data: WeaponData = get_current_weapon_data()
	_transition_timer = maxf(current_data.unequip_time if current_data != null else 0.18, 0.01)
	_set_state(WeaponState.UNEQUIPPING)
	if _viewmodel != null:
		_viewmodel.play_unequip()
	return true


func try_fire(just_pressed: bool = true) -> bool:
	if not _is_owner_alive():
		return false
	var rt: WeaponRuntimeState = get_current_runtime_state()
	if rt == null or rt.data == null:
		return false
	if current_state != WeaponState.IDLE and current_state != WeaponState.FIRING:
		return false
	if _fire_cooldown > 0.0:
		return false
	if not rt.can_fire():
		return false

	if rt.data.fire_mode == WeaponData.FireMode.SEMI_AUTO and not just_pressed:
		return false

	rt.consume_round()
	_fire_cooldown = rt.data.get_fire_interval()
	_set_state(WeaponState.FIRING)
	if _viewmodel != null:
		_viewmodel.play_fire()
	weapon_fired.emit(rt.data, rt.ammo_in_mag, rt.reserve_ammo)
	ammo_changed.emit(rt.data.weapon_id, rt.ammo_in_mag, rt.reserve_ammo)
	return true


func try_reload() -> bool:
	if not _is_owner_alive():
		return false
	var rt: WeaponRuntimeState = get_current_runtime_state()
	if rt == null or rt.data == null:
		return false
	if current_state != WeaponState.IDLE and current_state != WeaponState.FIRING:
		return false
	if not rt.can_reload():
		return false

	_fire_cooldown = 0.0
	_transition_timer = maxf(rt.data.reload_time, 0.05)
	_set_state(WeaponState.RELOADING)
	if _viewmodel != null:
		_viewmodel.play_reload()
	reload_started.emit(rt.data, _transition_timer)
	return true


func reset_state(start_idle: bool = true) -> void:
	_fire_cooldown = 0.0
	_transition_timer = 0.0
	_pending_slot = -1
	_semi_trigger_held = false
	for rt: WeaponRuntimeState in _states:
		rt.reset_ammo()
	if _states.is_empty():
		current_slot = -1
		_set_state(WeaponState.HOLSTERED)
		if _viewmodel != null:
			_viewmodel.set_weapon(null)
			_viewmodel.reset_visual_state()
		return
	current_slot = -1
	current_state = WeaponState.HOLSTERED
	equip_slot(0, start_idle)


func _rebuild_runtime_states() -> void:
	_states.clear()
	for weapon_data: WeaponData in weapon_loadout:
		if weapon_data != null and weapon_data.is_valid():
			_states.append(WeaponRuntimeState.new(weapon_data))


func _apply_equipped_weapon(weapon_data: WeaponData) -> void:
	if _viewmodel != null:
		_viewmodel.set_weapon(weapon_data)
	var rt: WeaponRuntimeState = get_current_runtime_state()
	if rt != null and weapon_data != null:
		weapon_equipped.emit(weapon_data, current_slot)
		ammo_changed.emit(weapon_data.weapon_id, rt.ammo_in_mag, rt.reserve_ammo)


func _update_timers(delta: float) -> void:
	if _fire_cooldown > 0.0:
		_fire_cooldown = maxf(_fire_cooldown - delta, 0.0)
		if _fire_cooldown == 0.0 and current_state == WeaponState.FIRING:
			_set_state(WeaponState.IDLE)

	if _transition_timer > 0.0:
		_transition_timer = maxf(_transition_timer - delta, 0.0)
		if _transition_timer == 0.0:
			_complete_transition()


func _complete_transition() -> void:
	match current_state:
		WeaponState.SWITCHING:
			if _pending_slot >= 0 and _pending_slot < _states.size():
				var next_slot: int = _pending_slot
				_pending_slot = -1
				current_slot = next_slot
				var next_data: WeaponData = _states[next_slot].data
				_apply_equipped_weapon(next_data)
				_transition_timer = maxf(next_data.equip_time, 0.01)
				_set_state(WeaponState.EQUIPPING)
				if _viewmodel != null:
					_viewmodel.play_equip()
			else:
				_set_state(WeaponState.IDLE)
		WeaponState.EQUIPPING:
			_set_state(WeaponState.IDLE)
			if _viewmodel != null:
				_viewmodel.play_idle()
		WeaponState.UNEQUIPPING:
			current_slot = -1
			_set_state(WeaponState.HOLSTERED)
			if _viewmodel != null:
				_viewmodel.set_weapon(null)
		WeaponState.RELOADING:
			var rt: WeaponRuntimeState = get_current_runtime_state()
			if rt != null and rt.data != null:
				rt.complete_reload()
				reload_finished.emit(rt.data, rt.ammo_in_mag, rt.reserve_ammo)
				ammo_changed.emit(rt.data.weapon_id, rt.ammo_in_mag, rt.reserve_ammo)
			_set_state(WeaponState.IDLE)
			if _viewmodel != null:
				_viewmodel.play_idle()


func _poll_inputs() -> void:
	if not _is_owner_alive():
		_semi_trigger_held = false
		return
	if InputRouter.is_action_just_pressed(&"switch_weapon"):
		switch_weapon()
		return

	if InputRouter.is_action_just_pressed(&"reload"):
		try_reload()
		return

	var fire_pressed: bool = InputRouter.is_action_pressed(&"fire")
	if fire_pressed:
		var just_pressed: bool = not _semi_trigger_held
		_semi_trigger_held = true
		try_fire(just_pressed)
	else:
		_semi_trigger_held = false


func _is_owner_alive() -> bool:
	if _health_component == null:
		_health_component = get_node_or_null(health_component_path) as HealthComponent
	if _health_component == null:
		return true
	return _health_component.is_alive()


func _update_viewmodel(delta: float) -> void:
	if _viewmodel == null:
		return
	var horizontal_speed: float = 0.0
	var on_floor: bool = true
	if _owner_body != null:
		horizontal_speed = Vector2(_owner_body.velocity.x, _owner_body.velocity.z).length()
		on_floor = _owner_body.is_on_floor()

	var is_crouching: bool = false
	if _movement_controller != null:
		is_crouching = bool(_movement_controller.get("is_crouching"))
	var is_sprinting: bool = InputRouter.is_action_pressed(&"sprint") and horizontal_speed > 5.5 and not is_crouching
	var is_aiming: bool = (
		InputRouter.is_action_pressed(&"aim")
		and (current_state == WeaponState.IDLE or current_state == WeaponState.FIRING)
	)
	var look_input: Vector2 = Vector2.ZERO
	if _camera_controller != null:
		var raw_look: Variant = _camera_controller.get("last_look_input")
		if raw_look is Vector2:
			look_input = raw_look as Vector2

	_viewmodel.update_viewmodel(delta, horizontal_speed, on_floor, is_sprinting, is_crouching, is_aiming, look_input)


func _set_state(new_state: WeaponState) -> void:
	if current_state == new_state:
		return
	previous_state = current_state
	current_state = new_state
	weapon_state_changed.emit(current_state, previous_state)
