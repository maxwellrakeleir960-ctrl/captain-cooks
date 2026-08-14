extends Node

const SFX_BUS: StringName = &"Sfx"
const MUSIC_BUS: StringName = &"Music"

const SFX_VOICES: int = 6
const DUCK_DB: float = -14.0
const DUCK_SECONDS: float = 0.18

const TAP: StringName = &"tap"
const SAIL: StringName = &"sail"
const SAFE_REVEAL: StringName = &"safe_reveal"
const PERIL_REVEAL: StringName = &"peril_reveal"
const COLLECT: StringName = &"collect"
const RANK_UP: StringName = &"rank_up"
const CHEST_OPEN: StringName = &"chest_open"
const WHEEL_TICK: StringName = &"wheel_tick"

const SFX_FILES: Dictionary = {
	TAP: "res://audio/sfx/tap.wav",
	SAIL: "res://audio/sfx/sail.wav",
	SAFE_REVEAL: "res://audio/sfx/safe_reveal.wav",
	PERIL_REVEAL: "res://audio/sfx/peril_reveal.wav",
	COLLECT: "res://audio/sfx/collect.wav",
	RANK_UP: "res://audio/sfx/rank_up.wav",
	CHEST_OPEN: "res://audio/sfx/chest_open.wav",
	WHEEL_TICK: "res://audio/sfx/wheel_tick.wav",
}

const BUZZES: Dictionary = {
	TAP: 12,
	SAIL: 20,
	SAFE_REVEAL: 28,
	PERIL_REVEAL: 90,
	COLLECT: 45,
	RANK_UP: 40,
	CHEST_OPEN: 35,
	WHEEL_TICK: 8,
}

const MENU_BED: StringName = &"menu"
const VOYAGE_BED: StringName = &"voyage"

const MUSIC_FILES: Dictionary = {
	MENU_BED: "res://audio/music/menu_bed.ogg",
	VOYAGE_BED: "res://audio/music/voyage_bed.ogg",
}

var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _bed: AudioStreamPlayer = null
var _bed_playing: StringName = &""
var _cache: Dictionary = {}


func _ready() -> void:
	_ensure_bus(SFX_BUS)
	_ensure_bus(MUSIC_BUS)

	for i in SFX_VOICES:
		var voice := AudioStreamPlayer.new()
		voice.bus = SFX_BUS
		add_child(voice)
		_voices.append(voice)

	_bed = AudioStreamPlayer.new()
	_bed.bus = MUSIC_BUS
	add_child(_bed)
	_bed.finished.connect(_on_bed_finished)

	Crier.options_changed.connect(_apply_options)
	_apply_options()


func play(id: StringName, pitch_spread: float = 0.06) -> void:
	thump(id)
	if not Ledger.sound_on:
		return
	var stream: AudioStream = _stream_for(String(SFX_FILES.get(id, "")))
	if stream == null:
		return

	var voice: AudioStreamPlayer = _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	voice.stream = stream
	voice.pitch_scale = randf_range(1.0 - pitch_spread, 1.0 + pitch_spread)
	voice.play()


func thump(id: StringName) -> void:
	if not Ledger.haptics_on:
		return
	if not OS.has_feature("mobile"):
		return
	var ms: int = int(BUZZES.get(id, 0))
	if ms > 0:
		Input.vibrate_handheld(ms)


func play_bed(id: StringName) -> void:
	if _bed_playing == id and _bed.playing:
		return
	var stream: AudioStream = _stream_for(String(MUSIC_FILES.get(id, "")))
	_bed_playing = id
	if stream == null:
		return
	_bed.stream = stream
	if Ledger.music_on:
		_bed.play()


func stop_bed() -> void:
	_bed_playing = &""
	_bed.stop()


func duck(seconds: float = 0.9) -> void:
	var bus: int = AudioServer.get_bus_index(MUSIC_BUS)
	if bus < 0:
		return
	var tween: Tween = create_tween()
	tween.tween_method(_set_music_db, 0.0, DUCK_DB, DUCK_SECONDS)
	tween.tween_interval(seconds)
	tween.tween_method(_set_music_db, DUCK_DB, 0.0, DUCK_SECONDS)


func _set_music_db(value: float) -> void:
	var bus: int = AudioServer.get_bus_index(MUSIC_BUS)
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, value)


func _apply_options() -> void:
	var sfx_bus: int = AudioServer.get_bus_index(SFX_BUS)
	if sfx_bus >= 0:
		AudioServer.set_bus_mute(sfx_bus, not Ledger.sound_on)

	var music_bus: int = AudioServer.get_bus_index(MUSIC_BUS)
	if music_bus >= 0:
		AudioServer.set_bus_mute(music_bus, not Ledger.music_on)

	if Ledger.music_on and not _bed_playing.is_empty() and not _bed.playing:
		if _bed.stream != null:
			_bed.play()
	elif not Ledger.music_on:
		_bed.stop()


func _ensure_bus(bus_name: StringName) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	var index: int = AudioServer.bus_count
	AudioServer.add_bus(index)
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, &"Master")


func _stream_for(path: String) -> AudioStream:
	if path.is_empty():
		return null
	if _cache.has(path):
		return _cache[path]
	if not ResourceLoader.exists(path):
		_cache[path] = null
		return null

	var stream: AudioStream = load(path) as AudioStream
	_cache[path] = stream
	return stream


func _on_bed_finished() -> void:
	if Ledger.music_on and _bed.stream != null:
		_bed.play()
