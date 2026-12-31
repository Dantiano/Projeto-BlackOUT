extends SceneTree
## Phase 04 automated test suite for Combat System, Hit Detection, Damage, and Health.
## Execute with:
##   godot --headless --path . --script res://tests/phase_04_runner.gd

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
	print(" PROJECT BLACKOUT — PHASE 04 COMBAT & DAMAGE TEST SUITE")
	print(" Godot: ", Engine.get_version_info().string)
	print("==========================================================")

	var game_manager: Node = root.get_node_or_null(^"GameManager")
	var input_router: Node = root.get_node_or_null(^"InputRouter")
	_assert(game_manager != null and input_router != null, "Autoloads mounted")
	if game_manager == null or input_router == null:
		_finish()
		return
	game_manager.set_game_state(game_manager.GameState.IN_MATCH)

	var packed: PackedScene = load("res://scenes/player/player_test.tscn") as PackedScene
	_assert(packed != null, "Arena with CombatSystem & CombatDummy loads")
	if packed == null:
		_finish()
		return

	var arena: Node3D = packed.instantiate() as Node3D
	root.add_child(arena)
	await process_frame
	await _advance_physics(4)

	var player: CharacterBody3D = arena.get_node_or_null(^"Player") as CharacterBody3D
	var dummy: CharacterBody3D = arena.get_node_or_null(^"CombatDummy") as CharacterBody3D
	var cover_wall: StaticBody3D = arena.get_node_or_null(^"CoverWall") as StaticBody3D
	var metal_plate: StaticBody3D = arena.get_node_or_null(^"MetalPlate") as StaticBody3D
	var weapon_ctrl: Node = arena.get_node_or_null(^"Player/WeaponController")
	var player_health: Node = arena.get_node_or_null(^"Player/HealthComponent")
	var combat: Node = arena.get_node_or_null(^"Player/CombatSystem")
	var fire_ctrl: Node = arena.get_node_or_null(^"Player/CombatSystem/WeaponFireController")
	var hit_det: Node = arena.get_node_or_null(^"Player/CombatSystem/HitDetection")
	var impact_mgr: Node = arena.get_node_or_null(^"Player/CombatSystem/ImpactManager")
	var hit_fb: Node = arena.get_node_or_null(^"Player/CombatSystem/HitFeedback")
	var combat_events: Node = arena.get_node_or_null(^"Player/CombatSystem/CombatEvents")
	var dummy_health: Node = arena.get_node_or_null(^"CombatDummy/HealthComponent")
	var dummy_receiver: Node = arena.get_node_or_null(^"CombatDummy/DamageReceiver")

	# 1. Load CombatSystem & modules
	_assert(combat != null and fire_ctrl != null and hit_det != null and impact_mgr != null and hit_fb != null and combat_events != null, "1. CombatSystem and all 5 submodules load cleanly")
	_assert(player_health != null and dummy != null and dummy_health != null and dummy_receiver != null, "Player & CombatDummy HealthComponent/DamageReceiver mounted")
	if combat == null or dummy == null or weapon_ctrl == null:
		_finish()
		return

	var rifle_data: Resource = load("res://resources/weapons/rifle_data.tres") as Resource
	var pistol_data: Resource = load("res://resources/weapons/pistol_data.tres") as Resource
	var rifle_profile: Resource = rifle_data.get("damage_profile")
	var pistol_profile: Resource = pistol_data.get("damage_profile")
	var calc_script: GDScript = load("res://scripts/damage/damage_calculator.gd") as GDScript
	var hit_result_script: GDScript = load("res://scripts/damage/hit_result.gd") as GDScript
	_assert(rifle_profile != null and pistol_profile != null, "Rifle & Pistol WeaponData link DamageProfile resources")

	# Signal tracking
	var combat_signals: Dictionary = {"shot": 0, "hit": 0, "elim": 0}
	var fb_signals: Dictionary = {"hit": 0, "kill": 0, "headshot": false, "shot_audio": 0}
	var dummy_deaths: Array[int] = [0]
	var last_weapon_on_dummy: Array[StringName] = [&""]

	var on_shot: Callable = func(_e: RefCounted) -> void: combat_signals["shot"] += 1
	var on_hit: Callable = func(_e: RefCounted) -> void: combat_signals["hit"] += 1
	var on_elim: Callable = func(_e: RefCounted) -> void: combat_signals["elim"] += 1
	var on_fb_hit: Callable = func(hs: bool, _k: bool, _w: StringName) -> void:
		fb_signals["hit"] += 1
		if hs:
			fb_signals["headshot"] = true
	var on_fb_kill: Callable = func(_w: StringName, _r: StringName) -> void: fb_signals["kill"] += 1
	var on_fb_shot: Callable = func(_w: StringName) -> void: fb_signals["shot_audio"] += 1
	var on_dummy_die: Callable = func(_a: Node, w: StringName, _r: StringName) -> void:
		dummy_deaths[0] += 1
		last_weapon_on_dummy[0] = w
	combat_events.shot_processed.connect(on_shot)
	combat_events.target_hit.connect(on_hit)
	combat_events.target_eliminated.connect(on_elim)
	hit_fb.hit_confirmed.connect(on_fb_hit)
	hit_fb.kill_confirmed.connect(on_fb_kill)
	hit_fb.shot_audio_triggered.connect(on_fb_shot)
	dummy_health.died.connect(on_dummy_die)

	# 7, 8, 9, 10, 11, 12. Pure DamageCalculator verification (regions + distance falloff)
	var hr: RefCounted = hit_result_script.new()
	hr.set("hit", true)
	hr.set("is_valid_target", true)
	hr.set("distance", 5.0)

	hr.set("hit_region", &"torso")
	var ev_torso: RefCounted = calc_script.call("calculate", rifle_profile, hr, &"rifle_mk1", player)
	_assert(is_equal_approx(float(ev_torso.get("amount")), 28.0), "7/9. Rifle base & torso (1.0x) damage = 28.0 (actual=%.2f)" % float(ev_torso.get("amount")))

	hr.set("hit_region", &"head")
	var ev_head: RefCounted = calc_script.call("calculate", rifle_profile, hr, &"rifle_mk1", player)
	_assert(is_equal_approx(float(ev_head.get("amount")), 56.0), "8. Head multiplier (2.0x) damage = 56.0 (actual=%.2f)" % float(ev_head.get("amount")))

	hr.set("hit_region", &"arms")
	var ev_arms: RefCounted = calc_script.call("calculate", rifle_profile, hr, &"rifle_mk1", player)
	_assert(is_equal_approx(float(ev_arms.get("amount")), 21.0), "10. Arms multiplier (0.75x) damage = 21.0 (actual=%.2f)" % float(ev_arms.get("amount")))

	hr.set("hit_region", &"legs")
	var ev_legs: RefCounted = calc_script.call("calculate", rifle_profile, hr, &"rifle_mk1", player)
	_assert(is_equal_approx(float(ev_legs.get("amount")), 21.0), "11. Legs multiplier (0.75x) damage = 21.0 (actual=%.2f)" % float(ev_legs.get("amount")))

	hr.set("hit_region", &"torso")
	hr.set("distance", 55.0)
	var ev_far: RefCounted = calc_script.call("calculate", rifle_profile, hr, &"rifle_mk1", player)
	_assert(is_equal_approx(float(ev_far.get("amount")), 14.0), "12a. Distance falloff reaches min_damage=14.0 at 55m (actual=%.2f)" % float(ev_far.get("amount")))
	hr.set("distance", 36.5) # Midpoint between 18m and 55m -> 21.0
	var ev_mid: RefCounted = calc_script.call("calculate", rifle_profile, hr, &"rifle_mk1", player)
	_assert(float(ev_mid.get("amount")) > 14.5 and float(ev_mid.get("amount")) < 27.5, "12b. Mid-range distance falloff interpolates smoothly (actual=%.2f)" % float(ev_mid.get("amount")))

	# 2, 3, 4, 6. Real world physics hitscan tests against CombatDummy anatomical hitboxes
	dummy.call("reset_dummy")
	await _advance_physics(2)
	var world: World3D = player.get_world_3d()
	var exclude: Array[RID] = [player.get_rid()]
	var dummy_pos: Vector3 = dummy.global_position

	# Test self-ignore (firing directly inside player's capsule origin)
	var self_hit: RefCounted = hit_det.call("perform_hitscan", player.global_position + Vector3(0, 1.0, 0), Vector3.UP, 2.0, exclude, world)
	_assert(self_hit.get("collider") != player, "4. Hitscan ignores shooter's own body")

	# Shoot HeadHitbox directly
	var head_origin: Vector3 = dummy_pos + Vector3(0.0, 1.62, 5.0)
	var hit_head: RefCounted = fire_ctrl.call("fire_hitscan", head_origin, Vector3(0, 0, -1), rifle_data, player, exclude, world)
	_assert(bool(hit_head.get("target_hit")), "2/3. Hitscan detects CombatDummy target")
	_assert(hit_head.get("hit_region") == &"head", "6a. Anatomical region detected as 'head' (actual=%s)" % str(hit_head.get("hit_region")))
	_assert(is_equal_approx(float(dummy_health.get("current_health")), 44.0), "13/14. Headshot reduces dummy HP 100 -> 44 (actual=%.2f)" % float(dummy_health.get("current_health")))
	_assert(hit_head.get("weapon_id") == &"rifle_mk1", "26. Responsible weapon_id stamped as 'rifle_mk1'")
	_assert(int(fb_signals["hit"]) >= 1 and bool(fb_signals["headshot"]), "24. HitFeedback signals hit & headshot confirmation")

	# Shoot LegsHitbox directly
	var legs_origin: Vector3 = dummy_pos + Vector3(-0.14, 0.41, 5.0)
	var hit_legs: RefCounted = fire_ctrl.call("fire_hitscan", legs_origin, Vector3(0, 0, -1), rifle_data, player, exclude, world)
	_assert(hit_legs.get("hit_region") == &"legs", "6b. Anatomical region detected as 'legs' (actual=%s)" % str(hit_legs.get("hit_region")))
	_assert(is_equal_approx(float(dummy_health.get("current_health")), 23.0), "Legs shot reduces dummy HP 44 -> 23 (actual=%.2f)" % float(dummy_health.get("current_health")))

	# 15, 16, 17, 18. Lethal shot (pistol headshot = 44 > 23 HP left), no negative HP, single death event
	var lethal_origin: Vector3 = dummy_pos + Vector3(0.0, 1.62, 5.0)
	var lethal_ev: RefCounted = fire_ctrl.call("fire_hitscan", lethal_origin, Vector3(0, 0, -1), pistol_data, player, exclude, world)
	_assert(bool(lethal_ev.get("is_lethal")), "Lethal pistol headshot flagged is_lethal=true (dmg=%.2f)" % float(lethal_ev.get("amount")))
	_assert(is_equal_approx(float(dummy_health.get("current_health")), 0.0), "15. Health clamped at 0.0 (never negative)")
	_assert(bool(dummy_health.get("is_dead")), "16. Entity enters dead state")
	_assert(last_weapon_on_dummy[0] == &"pistol_p9", "28. Bot HealthComponent tracks eliminating weapon ('pistol_p9')")
	_assert(int(fb_signals["kill"]) == 1 and int(combat_signals["elim"]) == 1, "25/27. Kill feedback and target_eliminated signals emitted")

	# Attempt extra damage after death & duplicate death prevention
	var extra_applied: float = float(dummy_health.call("apply_damage", 50.0, player, &"rifle_mk1", &"head"))
	var extra_heal: float = float(dummy_health.call("heal", 40.0))
	_assert(extra_applied == 0.0, "18. Damage blocked after entity death")
	_assert(extra_heal == 0.0, "Healing blocked on dead entity")
	_assert(dummy_deaths[0] == 1, "17. Died signal emitted strictly once")

	# 19 & 20. Reset & heal while alive
	dummy.call("reset_dummy")
	await _advance_physics(2)
	_assert(bool(dummy_health.call("is_alive")) and is_equal_approx(float(dummy_health.get("current_health")), 100.0), "20. reset_health restores alive state & 100 HP")
	dummy_health.call("apply_damage", 40.0, player, &"rifle_mk1", &"torso")
	var healed: float = float(dummy_health.call("heal", 25.0))
	_assert(is_equal_approx(healed, 25.0) and is_equal_approx(float(dummy_health.get("current_health")), 85.0), "19. Heal restores HP while alive (60 -> 85)")

	# 5. Obstacle occlusion & surface material detection
	var wall_pos: Vector3 = cover_wall.global_position
	dummy.global_position = wall_pos + Vector3(0.0, -1.18, -3.5)
	await _advance_physics(2)
	var wall_hit: RefCounted = fire_ctrl.call("fire_hitscan", wall_pos + Vector3(0.0, 0.0, 4.0), Vector3(0, 0, -1), rifle_data, player, exclude, world)
	_assert(not bool(wall_hit.get("target_hit")) and wall_hit.get("surface_type") == &"concrete", "5. Concrete CoverWall blocks shot before reaching dummy behind it")
	_assert(impact_mgr.get("last_surface_spawned") == &"concrete", "ImpactManager spawns concrete impact effect")

	var metal_pos: Vector3 = metal_plate.global_position
	var metal_hit: RefCounted = fire_ctrl.call("fire_hitscan", metal_pos + Vector3(0.0, 0.0, 4.0), Vector3(0, 0, -1), pistol_data, player, exclude, world)
	_assert(metal_hit.get("surface_type") == &"metal" and impact_mgr.get("last_surface_spawned") == &"metal", "Metal surface detected and impact effect spawned")

	# Pool cap check (spawn > MAX_ACTIVE_EFFECTS without growing pool)
	var pool_size_before: int = int(impact_mgr.call("get_pool_size"))
	for _i: int in range(24):
		impact_mgr.call("spawn_impact", metal_pos, Vector3(0, 0, 1), &"wood")
	_assert(int(impact_mgr.call("get_pool_size")) == pool_size_before and pool_size_before <= 16, "ImpactManager reuses fixed pool without unbounded allocations")

	# Restore dummy in open firing lane (x=-4, clear of LowCeiling at x=-2..2) directly in front of Player camera
	dummy.global_position = Vector3(-4.0, 0.02, -5.0)
	dummy.call("reset_dummy")
	player.call("reset_state", Transform3D(Basis.IDENTITY, Vector3(-4.0, 0.02, 0.0)))
	await _advance_physics(3)

	# 21. End-to-end rifle fire via WeaponController -> CombatSystem -> Dummy HP
	var audio_before: int = int(fb_signals["shot_audio"])
	var shots_before: int = int(combat_signals["shot"])
	var fired_rifle: bool = bool(weapon_ctrl.call("try_fire", true))
	var last_ev: RefCounted = combat.get("last_damage_event")
	var ev_info: String = "hit=%s region=%s dist=%.2f surface=%s" % [str(last_ev.get("target_hit")), str(last_ev.get("hit_region")), float(last_ev.get("distance")), str(last_ev.get("surface_type"))] if last_ev != null else "null"
	_assert(fired_rifle and int(combat_signals["shot"]) == shots_before + 1, "21a. WeaponController rifle shot triggers CombatSystem exactly once")
	_assert(int(fb_signals["shot_audio"]) == audio_before + 1, "Shot audio triggered exactly once (no duplicate feedback)")
	_assert(float(dummy_health.get("current_health")) < 100.0, "21b. Rifle camera ray damages dummy in front of crosshair (hp=%.2f %s)" % [float(dummy_health.get("current_health")), ev_info])

	# 22. End-to-end pistol fire via WeaponController -> CombatSystem
	dummy.call("reset_dummy")
	await _advance_physics(2)
	var hp_before_pistol: float = float(dummy_health.get("current_health"))
	weapon_ctrl.call("equip_slot", 1, true)
	var fired_pistol: bool = bool(weapon_ctrl.call("try_fire", true))
	var last_ev2: RefCounted = combat.get("last_damage_event")
	var ev_info2: String = "hit=%s region=%s dist=%.2f" % [str(last_ev2.get("target_hit")), str(last_ev2.get("hit_region")), float(last_ev2.get("distance"))] if last_ev2 != null else "null"
	_assert(fired_pistol and float(dummy_health.get("current_health")) < hp_before_pistol, "22. Pistol camera ray damages dummy (hp=%.2f %s)" % [float(dummy_health.get("current_health")), ev_info2])

	# 23. Reload blocks combat shot
	weapon_ctrl.call("try_reload")
	var shots_during_reload: int = int(combat_signals["shot"])
	var fired_while_reloading: bool = bool(weapon_ctrl.call("try_fire", true))
	_assert(not fired_while_reloading and int(combat_signals["shot"]) == shots_during_reload, "23. Reload blocks both WeaponController firing and CombatSystem shot processing")

	# Player death blocks combat actions cleanly
	player.call("reset_state", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.02, 0.0)))
	player_health.call("apply_damage", 150.0, dummy, &"rifle_mk1", &"torso")
	_assert(bool(player_health.get("is_dead")) and not bool(weapon_ctrl.call("try_fire", true)), "Player death blocks firing & holsters weapon")
	player.call("reset_state", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.02, 0.0)))
	_assert(bool(player_health.call("is_alive")), "Player reset_state revives player cleanly")

	# Cleanup signals
	combat_events.shot_processed.disconnect(on_shot)
	combat_events.target_hit.disconnect(on_hit)
	combat_events.target_eliminated.disconnect(on_elim)
	hit_fb.hit_confirmed.disconnect(on_fb_hit)
	hit_fb.kill_confirmed.disconnect(on_fb_kill)
	hit_fb.shot_audio_triggered.disconnect(on_fb_shot)
	dummy_health.died.disconnect(on_dummy_die)

	# Honest NOT_RUN hardware scenarios
	_mark_not_run("Audio output quality & volume mix (shot/hit/kill)", "Headless dummy audio driver")
	_mark_not_run("Visual impact markers, hitmarker HUD & dummy collapse on GPU", "No Vulkan GPU / display server")
	_mark_not_run("Gamepad / Android touchscreen combat feel & FPS", "No physical gamepad / Android device attached")

	input_router.release_all_virtual_actions()
	arena.queue_free()
	await process_frame
	_finish()


func _finish() -> void:
	print("==========================================================")
	print(" PHASE 04 SUMMARY: PASSED=%d | FAILED=%d | NOT_RUN=%d" % [_passed, _failed, _not_run])
	if not _failures.is_empty():
		print(" FAILURES:")
		for f: String in _failures:
			print("  - ", f)
	print("==========================================================")
	quit(1 if _failed > 0 else 0)
