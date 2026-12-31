extends Node
## Persistent user settings. Device-specific input tuning will be added in Phase 02.

const SETTINGS_PATH: String = "user://blackout_settings.cfg"

var master_volume: float = 1.0
var mouse_sensitivity: float = 0.12
var gamepad_sensitivity: float = 2.0
var invert_y_axis: bool = false
var quality_preset: String = "medium"


func _ready() -> void:
	load_settings()


func load_settings() -> void:
	var config := ConfigFile.new()
	var error: Error = config.load(SETTINGS_PATH)
	if error != OK:
		return

	master_volume = clampf(float(config.get_value("audio", "master_volume", 1.0)), 0.0, 1.0)
	mouse_sensitivity = clampf(float(config.get_value("input", "mouse_sensitivity", 0.12)), 0.01, 2.0)
	gamepad_sensitivity = clampf(float(config.get_value("input", "gamepad_sensitivity", 2.0)), 0.1, 10.0)
	invert_y_axis = bool(config.get_value("input", "invert_y_axis", false))
	quality_preset = str(config.get_value("graphics", "quality_preset", "medium"))


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("input", "mouse_sensitivity", mouse_sensitivity)
	config.set_value("input", "gamepad_sensitivity", gamepad_sensitivity)
	config.set_value("input", "invert_y_axis", invert_y_axis)
	config.set_value("graphics", "quality_preset", quality_preset)

	var error: Error = config.save(SETTINGS_PATH)
	if error != OK:
		push_error("Could not save settings. Error code: %s" % error)
