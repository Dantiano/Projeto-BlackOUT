extends Node
## Global match/application state. Gameplay-specific state belongs to match scenes.

signal game_state_changed(new_state: GameState)

enum GameState {
	BOOT,
	MENU,
	LOADING,
	IN_MATCH,
	PAUSED,
	RESULTS
}

var current_state: GameState = GameState.BOOT


func set_game_state(new_state: GameState) -> void:
	if current_state == new_state:
		return
	current_state = new_state
	game_state_changed.emit(current_state)


func is_in_match() -> bool:
	return current_state == GameState.IN_MATCH
