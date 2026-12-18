class_name BgmPlayer
extends Node
## Reusable Dual-Player BGM Controller supporting classic MIDI/JRPG Loop Points.
## - When loop_end_sec == 0.0: uses Godot's native sample-accurate OGG/MP3 loop + loop_offset.
## - When loop_end_sec > 0.0: triggers standby player at loop_start_sec with optional reverb-tail fade.

signal loop_triggered(loop_start_sec: float, loop_end_sec: float)

var track: BgmTrackData = null
var muted: bool = false

var _player_a: AudioStreamPlayer = null
var _player_b: AudioStreamPlayer = null
var _active: AudioStreamPlayer = null
var _standby: AudioStreamPlayer = null
var _target_db: float = -6.0
var _stream: AudioStream = null
var _fade_tween: Tween = null


func _ready() -> void:
	_player_a = AudioStreamPlayer.new()
	_player_b = AudioStreamPlayer.new()
	add_child(_player_a)
	add_child(_player_b)
	_active = _player_a
	_standby = _player_b


func load_and_play(p_track: BgmTrackData, from_sec: float = 0.0) -> bool:
	track = p_track
	if track == null or not ResourceLoader.exists(track.stream_path):
		return false

	var res := load(track.stream_path)
	if not (res is AudioStream):
		return false

	_stream = res as AudioStream
	_target_db = track.volume_db
	_apply_native_loop_flags()

	_stop_all()
	_active.stream = _stream
	_standby.stream = _stream
	_active.volume_db = _target_db
	_standby.volume_db = _target_db

	if not muted:
		_active.play(maxf(0.0, from_sec))
	return true


func _apply_native_loop_flags() -> void:
	if _stream == null or track == null:
		return
	var use_native := track.loop_enabled and track.loop_end_sec <= 0.001
	if _stream is AudioStreamOggVorbis:
		var ogg := _stream as AudioStreamOggVorbis
		ogg.loop = use_native
		ogg.loop_offset = track.loop_start_sec
	elif _stream is AudioStreamMP3:
		var mp3 := _stream as AudioStreamMP3
		mp3.loop = use_native
		mp3.loop_offset = track.loop_start_sec


func set_loop_points(start_sec: float, end_sec: float, tail_fade_sec: float = 0.10) -> void:
	if track == null:
		return
	var total_len := get_track_length()
	track.loop_start_sec = clampf(start_sec, 0.0, maxf(0.0, total_len - 0.2))
	if end_sec > 0.0:
		track.loop_end_sec = clampf(end_sec, track.loop_start_sec + 0.2, total_len)
	else:
		track.loop_end_sec = 0.0
	track.tail_fade_sec = clampf(tail_fade_sec, 0.0, 2.0)
	_apply_native_loop_flags()


func set_volume_db(db: float) -> void:
	_target_db = db
	if _active != null:
		_active.volume_db = _target_db


func set_muted(is_muted: bool) -> void:
	muted = is_muted
	if muted:
		_stop_all()
	elif _stream != null and track != null:
		_active.stream = _stream
		_active.volume_db = _target_db
		_active.play(0.0)


func ensure_playing() -> void:
	if muted or _stream == null or _active == null:
		return
	if not _active.playing:
		_active.volume_db = _target_db
		_active.play(0.0)


func is_playing() -> bool:
	return _active != null and _active.playing


func get_stream() -> AudioStream:
	return _stream


func get_track_length() -> float:
	if _stream == null:
		return 0.0
	return _stream.get_length()


func get_effective_loop_end() -> float:
	var total_len := get_track_length()
	if track != null and track.loop_end_sec > 0.001:
		return minf(track.loop_end_sec, total_len)
	return total_len


func get_current_position() -> float:
	if _active == null or not _active.playing:
		return 0.0
	return _active.get_playback_position() + AudioServer.get_time_since_last_mix()


## Jumps playback to `seconds_before` seconds prior to the effective loop end point.
## Returns the exact target timestamp jumped to.
func seek_before_loop_end(seconds_before: float) -> float:
	if _stream == null or track == null:
		return 0.0
	var end_pt := get_effective_loop_end()
	var target_pos := maxf(0.0, end_pt - maxf(0.1, seconds_before))
	_stop_all()
	if not muted:
		_active.stream = _stream
		_active.volume_db = _target_db
		_active.play(target_pos)
	return target_pos


func seek_to(pos_sec: float) -> void:
	if _stream == null or track == null:
		return
	var target_pos := clampf(pos_sec, 0.0, maxf(0.0, get_track_length() - 0.05))
	_stop_all()
	if not muted:
		_active.stream = _stream
		_active.volume_db = _target_db
		_active.play(target_pos)


func _process(_delta: float) -> void:
	if muted or track == null or _stream == null or not track.loop_enabled:
		return
	if _active == null or not _active.playing:
		return

	# Only run manual dual-player jump when custom loop_end_sec is configured.
	if track.loop_end_sec > 0.001:
		var pos := get_current_position()
		if pos >= track.loop_end_sec:
			_trigger_dual_loop()


func _trigger_dual_loop() -> void:
	var outgoing := _active
	var incoming := _standby
	_active = incoming
	_standby = outgoing

	incoming.stream = _stream
	incoming.volume_db = _target_db
	incoming.play(track.loop_start_sec)

	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()

	if track.tail_fade_sec > 0.005:
		_fade_tween = create_tween()
		_fade_tween.tween_property(outgoing, "volume_db", -50.0, track.tail_fade_sec)
		_fade_tween.tween_callback(outgoing.stop)
	else:
		outgoing.stop()

	loop_triggered.emit(track.loop_start_sec, track.loop_end_sec)


func _stop_all() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	if _player_a != null:
		_player_a.stop()
	if _player_b != null:
		_player_b.stop()
