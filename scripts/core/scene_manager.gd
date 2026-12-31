extends Node
## Centralized scene transitions. Call change_scene() from gameplay/UI systems.

signal scene_change_started(target_path: String)
signal scene_change_finished(target_path: String)
signal scene_change_failed(target_path: String, reason: String)

var _transition_in_progress: bool = false


func is_transitioning() -> bool:
	return _transition_in_progress


func change_scene(target_path: String) -> void:
	if _transition_in_progress:
		push_warning("Scene transition ignored: another transition is active.")
		return

	if target_path.is_empty():
		var empty_reason: String = "Target scene path is empty."
		push_error(empty_reason)
		scene_change_failed.emit(target_path, empty_reason)
		return

	if not ResourceLoader.exists(target_path, "PackedScene"):
		var missing_reason: String = "Scene does not exist or is not a PackedScene: %s" % target_path
		push_error(missing_reason)
		scene_change_failed.emit(target_path, missing_reason)
		return

	var tree: SceneTree = get_tree()
	if tree == null:
		var tree_reason: String = "SceneTree is unavailable."
		push_error(tree_reason)
		scene_change_failed.emit(target_path, tree_reason)
		return

	_transition_in_progress = true
	var previous_state: GameManager.GameState = GameManager.current_state
	scene_change_started.emit(target_path)
	GameManager.set_game_state(GameManager.GameState.LOADING)

	var error: Error = tree.change_scene_to_file(target_path)
	if error != OK:
		var err_reason: String = "Could not change scene. Error code: %s" % error
		push_error(err_reason)
		GameManager.set_game_state(previous_state)
		_transition_in_progress = false
		scene_change_failed.emit(target_path, err_reason)
		return

	# Godot defers scene swaps until the end of the current frame.
	await tree.process_frame
	_transition_in_progress = false
	scene_change_finished.emit(target_path)
