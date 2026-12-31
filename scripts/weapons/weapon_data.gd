class_name WeaponData
extends Resource
## Data-driven configuration for a single weapon.
## Replace `model_scene` with final art assets without changing WeaponController logic.

enum WeaponType {
	PRIMARY_RIFLE,
	SECONDARY_PISTOL,
}

enum FireMode {
	SEMI_AUTO,
	FULL_AUTO,
}

@export_group("Identity")
@export var weapon_id: StringName = &"weapon_unnamed"
@export var display_name: String = "Unnamed Weapon"
@export var weapon_type: WeaponType = WeaponType.PRIMARY_RIFLE
@export var fire_mode: FireMode = FireMode.SEMI_AUTO
@export var model_scene: PackedScene

@export_group("Ballistics & Ammo (Prototype Defaults)")
@export var damage_profile: DamageProfile
@export var fire_rate_rpm: float = 600.0
@export var magazine_size: int = 30
@export var reserve_ammo: int = 120
@export var reload_time: float = 1.8
@export var equip_time: float = 0.3
@export var unequip_time: float = 0.2

@export_group("Visual Recoil & Spread")
@export var recoil_position: Vector3 = Vector3(0.0, 0.012, 0.055)
@export var recoil_rotation_deg: Vector3 = Vector3(2.8, 0.6, 1.2)
@export var recoil_recovery_speed: float = 14.0
@export var visual_spread_deg: float = 1.2
@export var camera_recoil_pitch_deg: float = 0.35

@export_group("Viewmodel Transform")
@export var viewmodel_position: Vector3 = Vector3(0.24, -0.22, -0.44)
@export var viewmodel_rotation_deg: Vector3 = Vector3(0.0, 0.0, 0.0)
@export var aim_position: Vector3 = Vector3(0.0, -0.145, -0.34)
@export var aim_rotation_deg: Vector3 = Vector3(0.0, 0.0, 0.0)
@export var muzzle_offset: Vector3 = Vector3(0.0, 0.04, -0.52)
@export var left_hand_offset: Vector3 = Vector3(-0.02, -0.05, -0.22)
@export var right_hand_offset: Vector3 = Vector3(0.03, -0.09, 0.05)

@export_group("Motion & Animation")
@export var bob_multiplier: float = 1.0
@export var sway_multiplier: float = 1.0
@export var equip_anim_name: StringName = &"equip"
@export var unequip_anim_name: StringName = &"unequip"
@export var fire_anim_name: StringName = &"fire"
@export var reload_anim_name: StringName = &"reload"
@export var idle_anim_name: StringName = &"idle"


func get_fire_interval() -> float:
	if fire_rate_rpm <= 0.0:
		return 0.1
	return 60.0 / fire_rate_rpm


func is_valid() -> bool:
	return not String(weapon_id).is_empty() and magazine_size > 0 and fire_rate_rpm > 0.0
