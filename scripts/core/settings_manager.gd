extends Node
## Persistent user settings. Device-specific input tuning will be expanded in Phase 02.

signal settings_changed

const SETTINGS_PATH: String = "user://blackout_settings.cfg"

const DEFAULT_MASTER_VOLUME: float = 1.0
const DEFAULT_MOUSE_SENSITIVITY: float = 0.12
const DEFAULT_TOUCH_SENSITIVITY: float = 0.16
const DEFAULT_GAMEPAD_SENSITIVITY: float = 2.0
const DEFAULT_INVERT_Y_AXIS: bool = false
const DEFAULT_QUALITY_PRESET: String = "medium"
const ALLOWED_QUALITY_PRESETS: PackedStringArray = ["low", "medium", "high"]

var master_volume: float = DEFAULT_MASTER_VOLUME
var mouse_sensitivity: float = DEFAULT_MOUSE_SENSITIVITY
var touch_sensitivity: float = DEFAULT_TOUCH_SENSITIVITY
var gamepad_sensitivity: float = DEFAULT_GAMEPAD_SENSITIVITY
var invert_y_axis: bool = DEFAULT_INVERT_Y_AXIS
var quality_preset: String = DEFAULT_QUALITY_PRESET


func _ready() -> void:
	load_settings()


func load_settings() -> Error:
	var config := ConfigFile.new()
	var error: Error = config.load(SETTINGS_PATH)
	if error == ERR_FILE_NOT_FOUND:
		_apply_defaults()
		return error
	if error != OK:
		push_warning("Could not parse settings file (%s). Falling back to defaults. Error: %s" % [SETTINGS_PATH, error])
		_apply_defaults()
		return error

	master_volume = _read_finite_float(config, "audio", "master_volume", DEFAULT_MASTER_VOLUME, 0.0, 1.0)
	mouse_sensitivity = _read_finite_float(config, "input", "mouse_sensitivity", DEFAULT_MOUSE_SENSITIVITY, 0.01, 2.0)
	touch_sensitivity = _read_finite_float(config, "input", "touch_sensitivity", DEFAULT_TOUCH_SENSITIVITY, 0.01, 2.0)
	gamepad_sensitivity = _read_finite_float(config, "input", "gamepad_sensitivity", DEFAULT_GAMEPAD_SENSITIVITY, 0.1, 10.0)
	invert_y_axis = _read_bool(config, "input", "invert_y_axis", DEFAULT_INVERT_Y_AXIS)
	quality_preset = _read_quality_preset(config, "graphics", "quality_preset", DEFAULT_QUALITY_PRESET)
	settings_changed.emit()
	return OK


func save_settings() -> bool:
	var config := ConfigFile.new()
	config.set_value("audio", "master_volume", clampf(master_volume, 0.0, 1.0))
	config.set_value("input", "mouse_sensitivity", clampf(mouse_sensitivity, 0.01, 2.0))
	config.set_value("input", "touch_sensitivity", clampf(touch_sensitivity, 0.01, 2.0))
	config.set_value("input", "gamepad_sensitivity", clampf(gamepad_sensitivity, 0.1, 10.0))
	config.set_value("input", "invert_y_axis", invert_y_axis)
	config.set_value("graphics", "quality_preset", _sanitize_quality_preset(quality_preset))

	var error: Error = config.save(SETTINGS_PATH)
	if error != OK:
		push_error("Could not save settings. Error code: %s" % error)
		return false

	settings_changed.emit()
	return true


func reset_to_defaults(save_after: bool = true) -> void:
	_apply_defaults()
	if save_after:
		save_settings()
	else:
		settings_changed.emit()


func get_settings_summary() -> Dictionary:
	return {
		"master_volume": master_volume,
		"mouse_sensitivity": mouse_sensitivity,
		"touch_sensitivity": touch_sensitivity,
		"gamepad_sensitivity": gamepad_sensitivity,
		"invert_y_axis": invert_y_axis,
		"quality_preset": quality_preset,
	}


func _apply_defaults() -> void:
	master_volume = DEFAULT_MASTER_VOLUME
	mouse_sensitivity = DEFAULT_MOUSE_SENSITIVITY
	touch_sensitivity = DEFAULT_TOUCH_SENSITIVITY
	gamepad_sensitivity = DEFAULT_GAMEPAD_SENSITIVITY
	invert_y_axis = DEFAULT_INVERT_Y_AXIS
	quality_preset = DEFAULT_QUALITY_PRESET


func _read_finite_float(
	config: ConfigFile,
	section: String,
	key: String,
	default_value: float,
	min_value: float,
	max_value: float,
) -> float:
	var raw: Variant = config.get_value(section, key, default_value)
	var numeric: float = default_value
	if raw is float or raw is int:
		numeric = float(raw)
	else:
		push_warning("Invalid float setting [%s].%s=%s; using default %s." % [section, key, str(raw), default_value])
		return default_value

	if not is_finite(numeric):
		push_warning("Non-finite float setting [%s].%s; using default %s." % [section, key, default_value])
		return default_value

	return clampf(numeric, min_value, max_value)


func _read_bool(config: ConfigFile, section: String, key: String, default_value: bool) -> bool:
	var raw: Variant = config.get_value(section, key, default_value)
	if raw is bool:
		return raw
	push_warning("Invalid bool setting [%s].%s=%s; using default %s." % [section, key, str(raw), default_value])
	return default_value


func _read_quality_preset(config: ConfigFile, section: String, key: String, default_value: String) -> String:
	var raw: Variant = config.get_value(section, key, default_value)
	if raw is String:
		return _sanitize_quality_preset(raw)
	push_warning("Invalid preset setting [%s].%s=%s; using default %s." % [section, key, str(raw), default_value])
	return default_value


func _sanitize_quality_preset(value: String) -> String:
	var normalized: String = value.strip_edges().to_lower()
	if normalized in ALLOWED_QUALITY_PRESETS:
		return normalized
	return DEFAULT_QUALITY_PRESET
