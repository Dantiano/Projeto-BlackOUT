class_name WeaponRuntimeState
extends RefCounted
## Mutable per-weapon runtime ammo state kept independently from the immutable WeaponData Resource.

var data: WeaponData
var ammo_in_mag: int = 0
var reserve_ammo: int = 0


func _init(weapon_data: WeaponData) -> void:
	data = weapon_data
	reset_ammo()


func reset_ammo() -> void:
	if data == null:
		ammo_in_mag = 0
		reserve_ammo = 0
		return
	ammo_in_mag = maxi(data.magazine_size, 0)
	reserve_ammo = maxi(data.reserve_ammo, 0)


func can_fire() -> bool:
	return ammo_in_mag > 0


func can_reload() -> bool:
	if data == null:
		return false
	return ammo_in_mag < data.magazine_size and reserve_ammo > 0


func consume_round() -> bool:
	if ammo_in_mag <= 0:
		return false
	ammo_in_mag -= 1
	return true


func complete_reload() -> int:
	if data == null or not can_reload():
		return 0
	var needed: int = data.magazine_size - ammo_in_mag
	var loaded: int = mini(needed, reserve_ammo)
	ammo_in_mag += loaded
	reserve_ammo -= loaded
	return loaded
