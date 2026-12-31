extends Node3D
## Phase 01 diagnostic scene. This is not the final gameplay scene.


func _ready() -> void:
	GameManager.set_game_state(GameManager.GameState.BOOT)
	print("======================================")
	print(" PROJECT BLACKOUT — FOUNDATION CHECK")
	print(" Godot: ", Engine.get_version_info().string)
	print(" Renderer: ", RenderingServer.get_video_adapter_name())
	print(" Active input device: ", InputRouter.active_device)
	print("======================================")
