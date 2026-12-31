extends SceneTree
## Phase 03 automated test suite for Viewmodel and Weapon System.
## Execute with:
##   godot --headless --path . --script res://tests/phase_03_runner.gd

var _passed: int = 0
var _failed: int = 0
var _not_run: int = 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _assert(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("[PASS] ", label)
	else:
		_failed += 1
		_failures.append(label)
		print("[FAIL] ", label)


func _mark_not_run(label: String, reason: String) -> void:
	_not_run += 1
	print("[NOT_RUN] %s — %s" % [label, reason])


func _advance_physics(frames: int) -> void:
	for _i: int in range(frames):
		await physics_frame


func _run() -> void:
	print("==========================================================")
	print(" PROJECT BLACKOUT — PHASE 03 VIEWMODEL & WEAPONS TEST SUITE")
	print(" Godot: ", Engine.get_version_info().string)
	print("==========================================================")

	var input_router: Node = root.get_node_or_null(^"InputRouter")
	var game_manager: Node = root.get_node_or_null(^"GameManager")
	_assert(input_router != null and game_manager != null, "Autoloads InputRouter and GameManager mounted")
	if input_router == null or game_manager == null:
		_finish()
		return

	game_manager.set_game_state(game_manager.GameState.IN_MATCH)

	# 1. Load Player scene with Viewmodel & WeaponController
	var packed: PackedScene = load("res://scenes/player/player_test.tscn") as PackedScene
	_assert(packed != null, "Player test arena with Phase 03 weapons loads")
	if packed == null:
		_finish()
		return

	var arena: Node3D = packed.instantiate() as Node3D
	root.add_child(arena)
	await process_frame
	await _advance_physics(3)

	var player: CharacterBody3D = arena.get_node_or_null(^"Player") as CharacterBody3D
	var camera: Camera3D = arena.get_node_or_null(^"Player/CameraPivot/Camera3D") as Camera3D
	var viewmodel: Node3D = arena.get_node_or_null(^"Player/CameraPivot/Camera3D/ViewmodelRoot") as Node3D
	var weapon_ctrl: Node = arena.get_node_or_null(^"Player/WeaponController")
	_assert(player != null and camera != null, "Player and Camera3D exist")
	_assert(viewmodel != null, "1. ViewmodelRoot loads inside player hierarchy")
	_assert(viewmodel != null and viewmodel.get_parent() == camera, "2. ViewmodelRoot is a direct child of Camera3D")
	_assert(viewmodel != null and viewmodel.get_node_or_null(^"LeftHand") != null and viewmodel.get_node_or_null(^"RightHand") != null, "Viewmodel has LeftHand and RightHand tactical glove nodes")
	_assert(viewmodel != null and viewmodel.get_node_or_null(^"WeaponPivot/WeaponAnimation") is AnimationPlayer and viewmodel.get_node_or_null(^"ViewmodelAnimation") is AnimationPlayer, "Viewmodel has WeaponAnimation and ViewmodelAnimation players")
	_assert(weapon_ctrl != null, "WeaponController is mounted on Player")
	if viewmodel == null or weapon_ctrl == null:
		_finish()
		return

	# 3. Load weapon resources directly
	var rifle_data: Resource = load("res://resources/weapons/rifle_data.tres") as Resource
	var pistol_data: Resource = load("res://resources/weapons/pistol_data.tres") as Resource
	_assert(rifle_data != null and rifle_data.call("is_valid"), "3a. Rifle WeaponData resource loads and is valid")
	_assert(pistol_data != null and pistol_data.call("is_valid"), "3b. Pistol WeaponData resource loads and is valid")
	_assert(int(weapon_ctrl.call("get_slot_count")) == 2, "WeaponController loaded 2 weapons in loadout")

	# 4. Rifle equipped by default
	var active_data: Resource = weapon_ctrl.call("get_current_weapon_data")
	_assert(active_data != null and active_data.get("weapon_id") == &"rifle_mk1", "4. Rifle is equipped initially (slot 0)")
	_assert(int(weapon_ctrl.call("get_ammo_in_mag")) == 30, "Rifle starts with 30 rounds in magazine")
	_assert(viewmodel.get("active_model_instance") != null, "Rifle placeholder model instantiated in WeaponModel")
	_assert(weapon_ctrl.call("get_state_name") == "IDLE", "Initial weapon state is IDLE")

	# Signals capture
	var fired_count: Array[int] = [0]
	var reload_events: Array[String] = []
	var switch_events: Array[String] = []
	var on_fired: Callable = func(_w: Resource, _m: int, _r: int) -> void: fired_count[0] += 1
	var on_reload_start: Callable = func(_w: Resource, _d: float) -> void: reload_events.append("start")
	var on_reload_end: Callable = func(_w: Resource, _m: int, _r: int) -> void: reload_events.append("end")
	var on_switch: Callable = func(from_w: Resource, to_w: Resource) -> void:
		switch_events.append("%s->%s" % [str(from_w.get("weapon_id")), str(to_w.get("weapon_id"))])
	weapon_ctrl.weapon_fired.connect(on_fired)
	weapon_ctrl.reload_started.connect(on_reload_start)
	weapon_ctrl.reload_finished.connect(on_reload_end)
	weapon_ctrl.weapon_switch_started.connect(on_switch)

	# 5 & 6 & 7. Switch to pistol + block switch during transition
	var switch_started: bool = bool(weapon_ctrl.call("switch_weapon"))
	_assert(switch_started and weapon_ctrl.call("get_state_name") == "SWITCHING", "6a. switch_weapon starts SWITCHING transition")
	_assert(not bool(weapon_ctrl.call("switch_weapon")), "7a. switch_weapon blocked during SWITCHING transition")
	_assert(not bool(weapon_ctrl.call("try_fire", true)), "7b. Firing blocked during SWITCHING transition")
	_assert(not bool(weapon_ctrl.call("try_reload")), "7c. Reload blocked during SWITCHING transition")

	# Advance past rifle unequip_time (0.22s) -> EQUIPPING pistol
	await _advance_physics(18)
	_assert(weapon_ctrl.call("get_state_name") == "EQUIPPING", "Switch progresses into EQUIPPING state")
	_assert(not bool(weapon_ctrl.call("switch_weapon")), "7d. switch_weapon blocked during EQUIPPING transition")
	_assert(not bool(weapon_ctrl.call("try_fire", true)), "7e. Firing blocked during EQUIPPING transition")

	# Advance past pistol equip_time (0.22s) -> IDLE with pistol
	await _advance_physics(18)
	active_data = weapon_ctrl.call("get_current_weapon_data")
	_assert(active_data != null and active_data.get("weapon_id") == &"pistol_p9", "5. Pistol equipped after switch completion")
	_assert(weapon_ctrl.call("get_state_name") == "IDLE", "6b. State returns to IDLE after pistol equip")
	_assert(switch_events.has("rifle_mk1->pistol_p9"), "6c. weapon_switch_started emitted rifle_mk1->pistol_p9")

	# 8. Semi-auto firing on pistol (blocks held fire, allows new press)
	var semi_first: bool = bool(weapon_ctrl.call("try_fire", true))
	await _advance_physics(12) # Wait past pistol cooldown (0.167s)
	var semi_held: bool = bool(weapon_ctrl.call("try_fire", false))
	var semi_second: bool = bool(weapon_ctrl.call("try_fire", true))
	_assert(semi_first and not semi_held and semi_second, "8. Pistol semi-auto fires once per trigger press and rejects held fire")
	_assert(int(weapon_ctrl.call("get_ammo_in_mag")) == 10, "Pistol ammo decremented correctly (12 -> 10)")

	# Switch back to rifle instantaneously for deterministic ammo/cadence tests
	weapon_ctrl.call("reset_state", true)
	active_data = weapon_ctrl.call("get_current_weapon_data")
	_assert(active_data != null and active_data.get("weapon_id") == &"rifle_mk1", "reset_state re-equips rifle slot 0")
	_assert(int(weapon_ctrl.call("get_ammo_in_mag")) == 30, "reset_state restores rifle mag to 30")

	# 9 & 10 & 11. Full-auto firing, cadence control, ammo consumption
	fired_count[0] = 0
	var fire_a: bool = bool(weapon_ctrl.call("try_fire", true))
	var fire_immediate: bool = bool(weapon_ctrl.call("try_fire", false)) # Blocked by RPM cooldown
	await _advance_physics(8) # 8/60s = 0.133s > 0.10s (600 RPM)
	var fire_auto: bool = bool(weapon_ctrl.call("try_fire", false)) # Allowed while held (full-auto)
	_assert(fire_a and not fire_immediate, "10. Fire cadence blocks rapid fire before interval elapsed")
	_assert(fire_auto, "9. Rifle full-auto fires again while trigger held after cadence interval")
	_assert(int(weapon_ctrl.call("get_ammo_in_mag")) == 28, "11. Rifle ammo consumed (30 -> 28)")
	_assert(fired_count[0] == 2, "weapon_fired signal emitted for each valid shot")

	# 16 & 17. Visual recoil kick and smooth recovery to zero
	var recoil_after_shot: Vector3 = viewmodel.get("recoil_pos_offset")
	_assert(recoil_after_shot.z > 0.01, "16. Firing kicks viewmodel recoil_pos_offset backward (actual=%.4f)" % recoil_after_shot.z)
	for _i: int in range(60):
		viewmodel.call("update_viewmodel", 0.016, 0.0, true, false, false, false, Vector2.ZERO)
	var recoil_recovered: Vector3 = viewmodel.get("recoil_pos_offset")
	var rot_recovered: Vector3 = viewmodel.get("recoil_rot_offset_deg")
	_assert(recoil_recovered.length() < 0.001 and rot_recovered.length() < 0.05, "17. Viewmodel recoil smoothly recovers to rest origin")

	# 18. Weapon sway & bobbing response
	viewmodel.call("reset_visual_state")
	viewmodel.call("update_viewmodel", 0.016, 0.0, true, false, false, false, Vector2(30.0, -15.0))
	var sway_offset: Vector3 = viewmodel.get("sway_pos_offset")
	_assert(sway_offset.x < -0.001 and sway_offset.y < -0.001, "18a. Weapon sway lags opposite to camera look input")
	for _i: int in range(12):
		viewmodel.call("update_viewmodel", 0.016, 5.2, true, false, false, false, Vector2.ZERO)
	var bob_offset: Vector3 = viewmodel.get("bob_pos_offset")
	_assert(bob_offset.length() > 0.0005, "18b. Movement bobbing animates weapon pivot while walking")

	# ADS blend check
	for _i: int in range(20):
		viewmodel.call("update_viewmodel", 0.016, 0.0, true, false, false, true, Vector2.ZERO)
	_assert(float(viewmodel.get("ads_blend")) > 0.9, "ADS blend smoothly transitions toward aimed pose")

	# 12. Block firing when magazine is empty
	weapon_ctrl.call("reset_state", true)
	var rt: RefCounted = weapon_ctrl.call("get_current_runtime_state")
	rt.set("ammo_in_mag", 0)
	_assert(not bool(weapon_ctrl.call("try_fire", true)), "12. Firing is strictly blocked when magazine is empty")

	# 15a. Block reload when magazine is already full
	rt.set("ammo_in_mag", 30)
	_assert(not bool(weapon_ctrl.call("try_reload")), "15a. Reload blocked when magazine is already full")

	# 15b. Block reload when reserve ammo is empty
	rt.set("ammo_in_mag", 5)
	rt.set("reserve_ammo", 0)
	_assert(not bool(weapon_ctrl.call("try_reload")), "15b. Reload blocked when reserve ammo is 0")

	# 13 & 14 & 15c. Start reload, block conflicting actions during reload, finish reload
	rt.set("ammo_in_mag", 10)
	rt.set("reserve_ammo", 35)
	reload_events.clear()
	var started_reload: bool = bool(weapon_ctrl.call("try_reload"))
	_assert(started_reload and weapon_ctrl.call("get_state_name") == "RELOADING", "13. Reload starts and enters RELOADING state")
	_assert(not bool(weapon_ctrl.call("try_fire", true)), "15c. Firing blocked during RELOADING")
	_assert(not bool(weapon_ctrl.call("try_reload")), "15d. Duplicate reload blocked during RELOADING")
	_assert(reload_events.has("start"), "reload_started signal emitted")

	# Advance past rifle reload_time (1.85s -> ~115 physics frames)
	await _advance_physics(120)
	_assert(weapon_ctrl.call("get_state_name") == "IDLE", "14a. State returns to IDLE after reload completes")
	_assert(int(weapon_ctrl.call("get_ammo_in_mag")) == 30, "14b. Magazine refilled to 30 after reload")
	_assert(int(weapon_ctrl.call("get_reserve_ammo")) == 15, "14c. Reserve ammo decremented accurately (35 -> 15)")
	_assert(reload_events.has("end"), "reload_finished signal emitted")

	# 19. InputRouter integration (virtual fire, reload, switch_weapon)
	weapon_ctrl.call("reset_state", true)
	input_router.set_virtual_action(&"fire", true)
	await _advance_physics(2)
	input_router.set_virtual_action(&"fire", false)
	_assert(int(weapon_ctrl.call("get_ammo_in_mag")) < 30, "19a. InputRouter fire action fires equipped weapon")

	input_router.set_virtual_action(&"reload", true)
	await _advance_physics(2)
	input_router.set_virtual_action(&"reload", false)
	_assert(weapon_ctrl.call("get_state_name") == "RELOADING", "19b. InputRouter reload action starts weapon reload")

	input_router.set_virtual_action(&"switch_weapon", true)
	await _advance_physics(2)
	input_router.set_virtual_action(&"switch_weapon", false)
	_assert(weapon_ctrl.call("get_state_name") == "SWITCHING", "19c. InputRouter switch_weapon action starts weapon switch")

	# 20. Full reset via player.reset_state()
	player.call("reset_state", player.global_transform)
	_assert(weapon_ctrl.call("get_state_name") == "IDLE", "20a. Player reset_state restores weapon state to IDLE")
	_assert(int(weapon_ctrl.call("get_ammo_in_mag")) == 30 and int(weapon_ctrl.call("get_reserve_ammo")) == 120, "20b. Player reset_state restores full rifle ammo")
	_assert(viewmodel.get("recoil_pos_offset") == Vector3.ZERO and float(viewmodel.get("ads_blend")) == 0.0, "20c. Player reset_state clears viewmodel recoil and ADS blend")

	# Pause freezes weapon input processing
	game_manager.set_game_state(game_manager.GameState.PAUSED)
	input_router.set_virtual_action(&"fire", true)
	await _advance_physics(4)
	input_router.set_virtual_action(&"fire", false)
	_assert(int(weapon_ctrl.call("get_ammo_in_mag")) == 30, "PAUSED GameState blocks InputRouter firing")
	game_manager.set_game_state(game_manager.GameState.IN_MATCH)

	# Holster check
	var holstered: bool = bool(weapon_ctrl.call("holster_weapon"))
	_assert(holstered and weapon_ctrl.call("get_state_name") == "UNEQUIPPING", "holster_weapon transitions to UNEQUIPPING")
	await _advance_physics(20)
	_assert(weapon_ctrl.call("get_state_name") == "HOLSTERED", "holster_weapon completes in HOLSTERED state")
	_assert(not bool(weapon_ctrl.call("try_fire", true)), "Firing blocked while HOLSTERED")

	# Cleanup signals
	weapon_ctrl.weapon_fired.disconnect(on_fired)
	weapon_ctrl.reload_started.disconnect(on_reload_start)
	weapon_ctrl.reload_finished.disconnect(on_reload_end)
	weapon_ctrl.weapon_switch_started.disconnect(on_switch)

	# Honest NOT_RUN hardware items
	_mark_not_run("Visual viewmodel framing / clipping / muzzle flash glow on GPU", "Headless dummy renderer (no Vulkan GPU / display server)")
	_mark_not_run("Gamepad RT/LT/Y/X physical weapon controls", "No physical gamepad attached in container")
	_mark_not_run("Android touchscreen RELOAD/SWAP ergonomics & FPS", "No Android SDK/APK/physical device available")

	input_router.release_all_virtual_actions()
	arena.queue_free()
	await process_frame
	_finish()


func _finish() -> void:
	print("==========================================================")
	print(" PHASE 03 SUMMARY: PASSED=%d | FAILED=%d | NOT_RUN=%d" % [_passed, _failed, _not_run])
	if not _failures.is_empty():
		print(" FAILURES:")
		for f: String in _failures:
			print("  - ", f)
	print("==========================================================")
	quit(1 if _failed > 0 else 0)
