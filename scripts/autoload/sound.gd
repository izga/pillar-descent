extends Node
## Autoload "Sound": effects, Plop's voice, music and vibration.
## tools/make_audio.py generates every file in assets/audio.

const PATH := "res://assets/audio/%s.wav"
const MUSIC_DB := -13.0
## A pentatonic scale, in semitones. Flow climbs it one step at a time.
const SCALE := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]

var _players: Array[AudioStreamPlayer] = []
var _voice := AudioStreamPlayer.new()
var _music := AudioStreamPlayer.new()
var _mix := AudioStreamSynchronized.new()
var _next := 0
var _streams := {}
var _groove := -60.0
var _groove_goal := -60.0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for i in 10:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	add_child(_voice)
	add_child(_music)
	_mix.stream_count = 2
	for i in 2:
		var track: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % ["music", "music_groove"][i])
		track.loop = true
		_mix.set_sync_stream(i, track)
	_mix.set_sync_stream_volume(1, -60.0)
	_music.stream = _mix
	_music.volume_db = MUSIC_DB
	refresh_music()


func _process(delta: float) -> void:
	if _groove != _groove_goal:
		_groove = move_toward(_groove, _groove_goal, delta * (160.0 if _groove_goal > _groove else 40.0))
		_mix.set_sync_stream_volume(1, _groove)


func refresh_music() -> void:
	if SaveGame.settings.music and not _music.playing:
		_music.play()
	elif not SaveGame.settings.music:
		_music.stop()


## Drums join in while Plop is on a roll.
func set_groove(on: bool) -> void:
	_groove_goal = 0.0 if on else -60.0


func play(sound: String, pitch := 1.0, volume_db := 0.0) -> void:
	if not SaveGame.settings.sound:
		return
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	_start(player, sound, pitch, volume_db)


## Plop has one mouth, so a new line replaces the old one.
func say(sound: String, volume_db := -4.0) -> void:
	if SaveGame.settings.sound:
		_start(_voice, "voice_" + sound, randf_range(0.94, 1.1), volume_db)


func play_step(step: int) -> void:
	play("note", pow(2.0, SCALE[clampi(step, 0, SCALE.size() - 1)] / 12.0), -2.0)


func buzz(milliseconds: int) -> void:
	if SaveGame.settings.vibration and OS.has_feature("mobile"):
		Input.vibrate_handheld(milliseconds)


func _start(player: AudioStreamPlayer, sound: String, pitch: float, volume_db: float) -> void:
	if not _streams.has(sound):
		_streams[sound] = load(PATH % sound)
	player.stream = _streams[sound]
	player.pitch_scale = pitch
	player.volume_db = volume_db
	player.play()
