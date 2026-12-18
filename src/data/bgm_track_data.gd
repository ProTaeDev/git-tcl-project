class_name BgmTrackData
extends Resource
## Per-track BGM configuration supporting classic JRPG/MIDI-style Intro + Loop Points.
## Each track can independently choose:
## - Native gapless OGG loop (loop_end_sec = 0.0, optional loop_start_sec for Intro skip)
## - Custom mid-track loop end (loop_end_sec > 0.0) with dual-player reverb tail fade
## - One-shot playback (loop_enabled = false, e.g. Victory Fanfare)

@export var id: String = ""
@export var stream_path: String = ""
@export var loop_enabled: bool = true
## Seconds where the loop restarts after the first playthrough (0.0 = start of file).
@export var loop_start_sec: float = 0.0
## Seconds where the loop jumps back to loop_start_sec (0.0 = use full file length).
@export var loop_end_sec: float = 0.0
## Gentle fade-out duration for the outgoing reverb tail when looping via custom loop_end_sec.
@export var tail_fade_sec: float = 0.10
@export var volume_db: float = -6.0


static func create(
	p_id: String,
	p_path: String,
	p_loop: bool = true,
	p_start: float = 0.0,
	p_end: float = 0.0,
	p_tail_fade: float = 0.10,
	p_vol_db: float = -6.0
) -> BgmTrackData:
	var t := BgmTrackData.new()
	t.id = p_id
	t.stream_path = p_path
	t.loop_enabled = p_loop
	t.loop_start_sec = maxf(0.0, p_start)
	t.loop_end_sec = maxf(0.0, p_end)
	t.tail_fade_sec = clampf(p_tail_fade, 0.0, 2.0)
	t.volume_db = p_vol_db
	return t
