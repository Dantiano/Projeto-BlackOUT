extends Node
## Centralized scene transitions. Call change_scene() from gameplay/UI systems.

signal scene_change_started(target_path: String)
signal scene_change_finished(target_path: String)

var _transition_in_progress: bool = false


func change_scene(target_path: String) -> void:
	if _transition_in_progress:
		push_warning("Scene transition ignored: another transition is active.")
		return
	if not ResourceLoader.exists(target_path):
		push_error("Scene does not exist: %s" % target_path)
		return

	_transition_in_progress = true
	scene_change_started.emit(target_path)
	GameManager.set_game_state(GameManager.GameState.LOADING)

	var error: Error = get_tree().change_scene_to_file(target_path)
	if error != OK:
		push_error("Could not change scene. Error code: %s" % error)
		_transition_in_progress = false
		return

	_transition_in_progress = false
	scene_change_finished.emit(target_path)
