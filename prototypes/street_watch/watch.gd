extends "res://scripts/levels/salt_court.gd"
## Opt-in Salt Court variant. The campaign scene stays available for comparison.
const Lanes = preload("lanes.gd")
var tide_lock := preload("tide_lock.gd").new()
var watchman := preload("watchman.gd").new()
var weather := preload("weather.gd").new()
var extra_packs := 0

func _houses() -> void:
	super._houses()
	var before := _pack_spots.size()
	Lanes.build(self)
	add_child(weather)
	preload("districts.gd").build(kit,Lanes.SEALS,weather)
	extra_packs = _pack_spots.size() - before

func _start_play() -> void:
	super._start_play()
	add_child(tide_lock)
	tide_lock.build(self, Lanes.SEALS)
	watchman.prepare()
	add_child(watchman)
	weather.start(watchman)
