class_name ViewmodelController
extends Node3D
## First-person viewmodel presentation root nested under Camera3D.
## Handles replaceable weapon models, tactical gloved hand anchors, AnimationPlayer clips,
## procedural sway, movement bobbing, ADS blend, and smoothed visual recoil recovery.

const MAX_SWAY_OFFSET: Vector2 = Vector2(0.032, 0.024)
const MUZZLE_FLASH_DURATION: float = 0.045

@export var sway_position_scale: float = 0.0012
@export var sway_rotation_scale_deg: float = 0.14
@export var sway_smooth_speed: float = 10.0
@export var bob_frequency_walk: float = 9.0
@export var bob_frequency_sprint: float = 12.5
@export var bob_frequency_crouch: float = 6.2
@export var bob_amplitude_pos: Vector2 = Vector2(0.012, 0.009)
@export var ads_blend_speed: float = 11.0
@export var pose_smooth_speed: float = 14.0

@onready var weapon_pivot: Node3D = get_node_or_null(^"WeaponPivot") as Node3D
@onready var weapon_model_mount: Node3D = get_node_or_null(^"WeaponPivot/WeaponModel") as Node3D
@onready var muzzle_flash: Node3D = get_node_or_null(^"WeaponPivot/MuzzleFlash") as Node3D
@onready var weapon_animation: AnimationPlayer = get_node_or_null(^"WeaponPivot/WeaponAnimation") as AnimationPlayer
@onready var left_hand: Node3D = get_node_or_null(^"LeftHand") as Node3D
@onready var right_hand: Node3D = get_node_or_null(^"RightHand") as Node3D
@onready var viewmodel_animation: AnimationPlayer = get_node_or_null(^"ViewmodelAnimation") as AnimationPlayer

var current_weapon_data: WeaponData
var active_model_instance: Node3D
var recoil_pos_offset: Vector3 = Vector3.ZERO
var recoil_rot_offset_deg: Vector3 = Vector3.ZERO
var sway_pos_offset: Vector3 = Vector3.ZERO
var sway_rot_offset_deg: Vector3 = Vector3.ZERO
var bob_pos_offset: Vector3 = Vector3.ZERO
var ads_blend: float = 0.0
var last_animation_played: StringName = &""

var _pose_pos_offset: Vector3 = Vector3.ZERO
var _pose_rot_offset_deg: Vector3 = Vector3.ZERO
var _target_pose_pos: Vector3 = Vector3.ZERO
var _target_pose_rot_deg: Vector3 = Vector3.ZERO
var _bob_phase: float = 0.0
var _idle_phase: float = 0.0
var _muzzle_flash_timer: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_ensure_animation_libraries()
	if muzzle_flash != null:
		muzzle_flash.visible = false
	_apply_transform_immediate()


func set_weapon(weapon_data: WeaponData) -> void:
	current_weapon_data = weapon_data
	_clear_weapon_model()
	if weapon_data == null:
		return

	if weapon_data.model_scene != null and weapon_model_mount != null:
		var inst: Node = weapon_data.model_scene.instantiate()
		if inst is Node3D:
			active_model_instance = inst as Node3D
			weapon_model_mount.add_child(active_model_instance)
			_disable_shadows_recursive(active_model_instance)

	if muzzle_flash != null:
		var muzzle_marker: Marker3D = null
		if active_model_instance != null:
			muzzle_marker = active_model_instance.get_node_or_null(^"MuzzlePoint") as Marker3D
		muzzle_flash.position = muzzle_marker.position if muzzle_marker != null else weapon_data.muzzle_offset
		muzzle_flash.visible = false

	_update_hand_anchors(weapon_data)
	_apply_transform_immediate()


func update_viewmodel(
	delta: float,
	horizontal_speed: float,
	on_floor: bool,
	is_sprinting: bool,
	is_crouching: bool,
	is_aiming: bool,
	look_input: Vector2,
) -> void:
	if delta <= 0.0 or weapon_pivot == null:
		return

	var bob_mult: float = current_weapon_data.bob_multiplier if current_weapon_data != null else 1.0
	var sway_mult: float = current_weapon_data.sway_multiplier if current_weapon_data != null else 1.0
	var recovery_speed: float = current_weapon_data.recoil_recovery_speed if current_weapon_data != null else 14.0

	# ADS blend
	var target_ads: float = 1.0 if (is_aiming and current_weapon_data != null) else 0.0
	ads_blend = move_toward(ads_blend, target_ads, ads_blend_speed * delta)
	var motion_damp: float = lerpf(1.0, 0.25, ads_blend)

	# Weapon sway (lags behind camera look input)
	var desired_sway_x: float = clampf(-look_input.x * sway_position_scale * sway_mult, -MAX_SWAY_OFFSET.x, MAX_SWAY_OFFSET.x) * motion_damp
	var desired_sway_y: float = clampf(look_input.y * sway_position_scale * sway_mult, -MAX_SWAY_OFFSET.y, MAX_SWAY_OFFSET.y) * motion_damp
	var target_sway_pos := Vector3(desired_sway_x, desired_sway_y, 0.0)
	var target_sway_rot := Vector3(
		clampf(look_input.y * sway_rotation_scale_deg * sway_mult, -4.0, 4.0) * motion_damp,
		clampf(-look_input.x * sway_rotation_scale_deg * sway_mult, -5.0, 5.0) * motion_damp,
		clampf(-look_input.x * sway_rotation_scale_deg * 0.7 * sway_mult, -4.0, 4.0) * motion_damp,
	)
	var sway_alpha: float = clampf(sway_smooth_speed * delta, 0.0, 1.0)
	sway_pos_offset = sway_pos_offset.lerp(target_sway_pos, sway_alpha)
	sway_rot_offset_deg = sway_rot_offset_deg.lerp(target_sway_rot, sway_alpha)

	# Idle breathing & movement bobbing
	_idle_phase += delta * 1.8
	var idle_offset := Vector3(0.0, sin(_idle_phase) * 0.0022 * motion_damp, 0.0)
	if on_floor and horizontal_speed > 0.35:
		var freq: float = bob_frequency_walk
		var amp_scale: float = 1.0
		if is_sprinting:
			freq = bob_frequency_sprint
			amp_scale = 1.45
		elif is_crouching:
			freq = bob_frequency_crouch
			amp_scale = 0.65
		var speed_factor: float = clampf(horizontal_speed / 5.2, 0.25, 1.6)
		_bob_phase += delta * freq
		var target_bob := Vector3(
			cos(_bob_phase * 0.5) * bob_amplitude_pos.x * amp_scale * bob_mult * speed_factor * motion_damp,
			absf(sin(_bob_phase * 0.5)) * bob_amplitude_pos.y * amp_scale * bob_mult * speed_factor * motion_damp,
			0.0,
		)
		bob_pos_offset = bob_pos_offset.lerp(target_bob, clampf(10.0 * delta, 0.0, 1.0))
	else:
		bob_pos_offset = bob_pos_offset.lerp(idle_offset, clampf(6.0 * delta, 0.0, 1.0))

	# Smooth recoil recovery back to zero
	var recoil_alpha: float = clampf(recovery_speed * delta, 0.0, 1.0)
	recoil_pos_offset = recoil_pos_offset.lerp(Vector3.ZERO, recoil_alpha)
	recoil_rot_offset_deg = recoil_rot_offset_deg.lerp(Vector3.ZERO, recoil_alpha)
	if recoil_pos_offset.length_squared() < 0.0000001:
		recoil_pos_offset = Vector3.ZERO
	if recoil_rot_offset_deg.length_squared() < 0.00001:
		recoil_rot_offset_deg = Vector3.ZERO

	# Smooth pose offset (equip/unequip/reload/sprint lower)
	var pose_alpha: float = clampf(pose_smooth_speed * delta, 0.0, 1.0)
	_pose_pos_offset = _pose_pos_offset.lerp(_target_pose_pos, pose_alpha)
	_pose_rot_offset_deg = _pose_rot_offset_deg.lerp(_target_pose_rot_deg, pose_alpha)

	# Muzzle flash timer
	if _muzzle_flash_timer > 0.0:
		_muzzle_flash_timer -= delta
		if _muzzle_flash_timer <= 0.0 and muzzle_flash != null:
			muzzle_flash.visible = false

	_apply_transform_immediate()


func play_fire() -> void:
	if current_weapon_data != null:
		var spread_jitter: float = current_weapon_data.visual_spread_deg
		var yaw_jitter: float = _rng.randf_range(-spread_jitter * 0.45, spread_jitter * 0.45)
		var roll_jitter: float = _rng.randf_range(-current_weapon_data.recoil_rotation_deg.z, current_weapon_data.recoil_rotation_deg.z)
		recoil_pos_offset += current_weapon_data.recoil_position
		recoil_rot_offset_deg += Vector3(
			current_weapon_data.recoil_rotation_deg.x,
			yaw_jitter,
			roll_jitter,
		)
		# Clamp cumulative recoil so rapid fire stays crisp and readable
		recoil_pos_offset.z = clampf(recoil_pos_offset.z, 0.0, 0.14)
		recoil_pos_offset.y = clampf(recoil_pos_offset.y, 0.0, 0.045)
		recoil_rot_offset_deg.x = clampf(recoil_rot_offset_deg.x, 0.0, 9.5)
		_trigger_animation(current_weapon_data.fire_anim_name)
	else:
		recoil_pos_offset += Vector3(0.0, 0.012, 0.05)
		recoil_rot_offset_deg += Vector3(2.8, 0.0, 0.0)
		_trigger_animation(&"fire")

	if muzzle_flash != null:
		muzzle_flash.visible = true
		muzzle_flash.rotation_degrees.z = _rng.randf_range(0.0, 360.0)
		_muzzle_flash_timer = MUZZLE_FLASH_DURATION
	_apply_transform_immediate()


func play_equip() -> void:
	_pose_pos_offset = Vector3(0.0, -0.22, 0.06)
	_pose_rot_offset_deg = Vector3(-24.0, -10.0, 6.0)
	_target_pose_pos = Vector3.ZERO
	_target_pose_rot_deg = Vector3.ZERO
	var clip: StringName = current_weapon_data.equip_anim_name if current_weapon_data != null else &"equip"
	_trigger_animation(clip)
	_apply_transform_immediate()


func play_unequip() -> void:
	_target_pose_pos = Vector3(0.0, -0.24, 0.08)
	_target_pose_rot_deg = Vector3(-28.0, 10.0, -8.0)
	var clip: StringName = current_weapon_data.unequip_anim_name if current_weapon_data != null else &"unequip"
	_trigger_animation(clip)


func play_reload() -> void:
	_target_pose_pos = Vector3(-0.04, -0.10, 0.03)
	_target_pose_rot_deg = Vector3(-16.0, 14.0, 22.0)
	var clip: StringName = current_weapon_data.reload_anim_name if current_weapon_data != null else &"reload"
	_trigger_animation(clip)


func play_idle() -> void:
	_target_pose_pos = Vector3.ZERO
	_target_pose_rot_deg = Vector3.ZERO
	var clip: StringName = current_weapon_data.idle_anim_name if current_weapon_data != null else &"idle"
	_trigger_animation(clip)


func reset_visual_state() -> void:
	recoil_pos_offset = Vector3.ZERO
	recoil_rot_offset_deg = Vector3.ZERO
	sway_pos_offset = Vector3.ZERO
	sway_rot_offset_deg = Vector3.ZERO
	bob_pos_offset = Vector3.ZERO
	_pose_pos_offset = Vector3.ZERO
	_pose_rot_offset_deg = Vector3.ZERO
	_target_pose_pos = Vector3.ZERO
	_target_pose_rot_deg = Vector3.ZERO
	ads_blend = 0.0
	_muzzle_flash_timer = 0.0
	if muzzle_flash != null:
		muzzle_flash.visible = false
	_apply_transform_immediate()


func _apply_transform_immediate() -> void:
	if weapon_pivot == null:
		return
	var base_pos: Vector3 = Vector3(0.24, -0.22, -0.42)
	var base_rot: Vector3 = Vector3.ZERO
	if current_weapon_data != null:
		base_pos = current_weapon_data.viewmodel_position.lerp(current_weapon_data.aim_position, ads_blend)
		base_rot = current_weapon_data.viewmodel_rotation_deg.lerp(current_weapon_data.aim_rotation_deg, ads_blend)

	weapon_pivot.position = base_pos + sway_pos_offset + bob_pos_offset + recoil_pos_offset + _pose_pos_offset
	weapon_pivot.rotation_degrees = base_rot + sway_rot_offset_deg + recoil_rot_offset_deg + _pose_rot_offset_deg

	if current_weapon_data != null:
		_update_hand_anchors(current_weapon_data)


func _update_hand_anchors(weapon_data: WeaponData) -> void:
	if weapon_pivot == null:
		return
	if left_hand != null:
		left_hand.position = weapon_pivot.position + weapon_data.left_hand_offset
		left_hand.rotation_degrees = weapon_pivot.rotation_degrees + Vector3(12.0, -18.0, 20.0)
	if right_hand != null:
		right_hand.position = weapon_pivot.position + weapon_data.right_hand_offset
		right_hand.rotation_degrees = weapon_pivot.rotation_degrees + Vector3(8.0, 0.0, 0.0)


func _clear_weapon_model() -> void:
	if active_model_instance != null:
		active_model_instance.queue_free()
		active_model_instance = null
	if weapon_model_mount != null:
		for child: Node in weapon_model_mount.get_children():
			child.queue_free()


func _disable_shadows_recursive(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child: Node in node.get_children():
		_disable_shadows_recursive(child)


func _trigger_animation(clip_name: StringName) -> void:
	last_animation_played = clip_name
	if weapon_animation != null and weapon_animation.has_animation(clip_name):
		weapon_animation.stop()
		weapon_animation.play(clip_name)
	if viewmodel_animation != null and viewmodel_animation.has_animation(clip_name):
		viewmodel_animation.stop()
		viewmodel_animation.play(clip_name)


func _ensure_animation_libraries() -> void:
	var clip_lengths: Dictionary = {
		&"idle": 1.2,
		&"equip": 0.28,
		&"unequip": 0.20,
		&"fire": 0.12,
		&"reload": 1.0,
	}
	for player: AnimationPlayer in [weapon_animation, viewmodel_animation]:
		if player == null:
			continue
		if player.has_animation_library(&""):
			continue
		var library := AnimationLibrary.new()
		for clip_name: StringName in clip_lengths:
			var anim := Animation.new()
			anim.length = float(clip_lengths[clip_name])
			if clip_name == &"idle":
				anim.loop_mode = Animation.LOOP_LINEAR
			library.add_animation(clip_name, anim)
		player.add_animation_library(&"", library)
