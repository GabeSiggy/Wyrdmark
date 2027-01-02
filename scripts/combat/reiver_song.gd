class_name ReiverSong
extends AudioStreamPlayer
## The music box of Stephen's Reiver (specs/stephens-reiver SR12): one loop in four layers that
## play in step. The better he fights, the more of them you hear. Our own song, written by
## tools/audio/reiver_song.py.

const PARTS: Array[String] = ["drums", "bass", "guitar", "fiddle"]
const ALL := 4
const SILENT := -60.0
## Decibels for each part, and how fast one comes in or goes out.
const LOUD := -13.0
const FADE := 90.0

## How many parts should sound now.
var layers: int = 0
var _mix := AudioStreamSynchronized.new()
var _now: Array[float] = []


func _ready() -> void:
	_mix.stream_count = PARTS.size()
	for i in PARTS.size():
		var part := load("res://assets/music/reiver/%s.ogg" % PARTS[i]) as AudioStreamOggVorbis
		part.loop = true
		_mix.set_sync_stream(i, part)
		_mix.set_sync_stream_volume(i, SILENT)
		_now.append(SILENT)
	stream = _mix


func _process(delta: float) -> void:
	if not Sfx.tuning().sound_enabled:
		return
	var heard := false
	for i in PARTS.size():
		_now[i] = move_toward(_now[i], LOUD if i < layers else SILENT, FADE * delta)
		_mix.set_sync_stream_volume(i, _now[i])
		heard = heard or _now[i] > SILENT
	if heard != playing:
		if heard:
			play()
		else:
			stop()


func heard() -> int:
	return _now.filter(func(v: float) -> bool: return v > SILENT + 1.0).size()
