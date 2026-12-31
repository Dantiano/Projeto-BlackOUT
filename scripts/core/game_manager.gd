extends Node
## Global match/application state. Gameplay-specific state belongs to match scenes.

signal game_state_changed(new_state: GameState)

enum GameState {
	BOOT,
	MENU,
	LOADING,
	IN_MATCH,
	PAUSED,
	RESULTS,
}

var current_state: GameState = GameState.BOOT
var previous_state: GameState = GameState.BOOT


func set_game_state(new_state: GameState) -> void:
	if current_state == new_state:
		return
	previous_state = current_state
	current_state = new_state
	game_state_changed.emit(current_state)


func is_in_match() -> bool:
	return current_state == GameState.IN_MATCH


func get_state_name(state: GameState = current_state) -> String:
	var names: PackedStringArray = PackedStringArray([
		"BOOT",
		"MENU",
		"LOADING",
		"IN_MATCH",
		"PAUSED",
		"RESULTS",
	])
	var index: int = int(state)
	if index >= 0 and index < names.size():
		return names[index]
	return "UNKNOWN"
