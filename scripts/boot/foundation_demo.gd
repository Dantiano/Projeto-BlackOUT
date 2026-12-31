extends Node3D
## Phase 01 diagnostic scene. This is not the final gameplay scene.

@onready var _status_label: Label = $CanvasLayer/Status


func _ready() -> void:
	GameManager.set_game_state(GameManager.GameState.BOOT)

	var engine_version: String = Engine.get_version_info().string
	var rendering_method: String = RenderingServer.get_current_rendering_method()
	var video_adapter: String = RenderingServer.get_video_adapter_name()
	var os_name: String = OS.get_name()
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var missing_actions: Array[StringName] = InputRouter.get_missing_input_actions()
	var settings_summary: Dictionary = SettingsManager.get_settings_summary()

	var autoloads_ok: bool = (
		GameManager != null
		and SceneManager != null
		and SettingsManager != null
		and InputRouter != null
	)

	print("======================================")
	print(" PROJECT BLACKOUT — FOUNDATION CHECK")
	print(" Godot: ", engine_version)
	print(" OS: ", os_name, " | Viewport: ", vp_size)
	print(" Rendering method: ", rendering_method)
	print(" Video adapter: ", video_adapter)
	print(" Autoloads ready: ", autoloads_ok)
	print(" GameState: ", GameManager.get_state_name())
	print(" Active input device: ", InputRouter.active_device)
	print(" Missing InputMap actions: ", missing_actions)
	print(" Settings loaded: ", settings_summary)
	print("======================================")

	if _status_label != null:
		var lines: PackedStringArray = PackedStringArray([
			"PROJECT BLACKOUT — FASE 01 (FUNDAÇÃO TÉCNICA NATIVA)",
			"Engine: Godot %s | SO: %s" % [engine_version, os_name],
			"Renderizador ativo: %s | GPU: %s" % [rendering_method, video_adapter],
			"Autoloads: %s | Estado: %s" % ["OK" if autoloads_ok else "ERRO", GameManager.get_state_name()],
			"Input ativo: %s | Ações ausentes: %d" % [InputRouter.active_device, missing_actions.size()],
			"Preset gráfico salvo: %s | Volume: %.2f" % [
				str(settings_summary.get("quality_preset", "n/a")),
				float(settings_summary.get("master_volume", 0.0)),
			],
		])
		_status_label.text = "\n".join(lines)
