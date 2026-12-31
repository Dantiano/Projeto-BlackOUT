class_name HitFeedback
extends Node
## Visual and audio combat feedback: shot sound, hitmarker, headshot/kill confirmation, and damage taken.
## Generates tiny procedural placeholder AudioStreamWAV assets once at startup (no external .wav files required).

signal hit_confirmed(is_headshot: bool, is_kill: bool, weapon_id: StringName)
signal kill_confirmed(weapon_id: StringName, hit_region: StringName)
signal damage_taken_feedback(amount: float, hit_region: StringName)
signal shot_audio_triggered(weapon_id: StringName)

const HITMARKER_DURATION: float = 0.16
const KILL_DURATION: float = 0.35

var hitmarker_timer: float = 0.0
var kill_indicator_timer: float = 0.0
var last_hit_was_headshot: bool = false
var last_hit_was_kill: bool = false
var hit_confirm_count: int = 0
var kill_confirm_count: int = 0
var shot_audio_count: int = 0

var _audio_player: AudioStreamPlayer
var _rifle_stream: AudioStreamWAV
var _pistol_stream: AudioStreamWAV
var _hit_stream: AudioStreamWAV
var _kill_stream: AudioStreamWAV


func _ready() -> void:
	_audio_player = AudioStreamPlayer.new()
	_audio_player.name = "FeedbackAudio"
	add_child(_audio_player)
	_build_placeholder_streams()


func _process(delta: float) -> void:
	if hitmarker_timer > 0.0:
		hitmarker_timer = maxf(hitmarker_timer - delta, 0.0)
	if kill_indicator_timer > 0.0:
		kill_indicator_timer = maxf(kill_indicator_timer - delta, 0.0)


func play_shot(weapon_id: StringName) -> void:
	shot_audio_count += 1
	shot_audio_triggered.emit(weapon_id)
	var stream: AudioStreamWAV = _pistol_stream if String(weapon_id).contains("pistol") else _rifle_stream
	_play_stream(stream, -10.0)


func notify_hit(event: DamageEvent) -> void:
	if event == null or not event.target_hit:
		return
	hit_confirm_count += 1
	last_hit_was_headshot = event.is_headshot
	last_hit_was_kill = event.is_lethal
	hitmarker_timer = HITMARKER_DURATION
	hit_confirmed.emit(event.is_headshot, event.is_lethal, event.weapon_id)

	if event.is_lethal:
		kill_confirm_count += 1
		kill_indicator_timer = KILL_DURATION
		kill_confirmed.emit(event.weapon_id, event.hit_region)
		_play_stream(_kill_stream, -8.0)
	else:
		_play_stream(_hit_stream, -11.0)


func notify_damage_taken(amount: float, hit_region: StringName) -> void:
	damage_taken_feedback.emit(amount, hit_region)


func reset_feedback() -> void:
	hitmarker_timer = 0.0
	kill_indicator_timer = 0.0
	last_hit_was_headshot = false
	last_hit_was_kill = false


func _play_stream(stream: AudioStreamWAV, volume_db: float) -> void:
	if _audio_player == null or stream == null:
		return
	# Skip audio hardware output safely when running headless dummy driver
	if DisplayServer.get_name() == "headless":
		return
	_audio_player.stream = stream
	_audio_player.volume_db = volume_db + linear_to_db(maxf(SettingsManager.master_volume, 0.001))
	_audio_player.play()


func _build_placeholder_streams() -> void:
	_rifle_stream = _make_pulse_wav(0.08, 190.0, 0.55)
	_pistol_stream = _make_pulse_wav(0.06, 320.0, 0.45)
	_hit_stream = _make_pulse_wav(0.045, 980.0, 0.1)
	_kill_stream = _make_pulse_wav(0.11, 1320.0, 0.05)


func _make_pulse_wav(duration: float, frequency: float, noise_mix: float) -> AudioStreamWAV:
	var mix_rate: int = 16000
	var sample_count: int = maxi(int(duration * float(mix_rate)), 1)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(frequency * 10.0)
	for i: int in range(sample_count):
		var t: float = float(i) / float(mix_rate)
		var env: float = pow(1.0 - (float(i) / float(sample_count)), 2.2)
		var tone: float = sin(TAU * frequency * t)
		var noise: float = rng.randf_range(-1.0, 1.0)
		var sample_f: float = clampf(lerpf(tone, noise, noise_mix) * env * 0.7, -1.0, 1.0)
		var pcm: int = int(sample_f * 32767.0)
		data.encode_s16(i * 2, pcm)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = data
	return wav
