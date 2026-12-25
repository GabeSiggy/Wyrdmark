class_name FireLight
extends OmniLight3D
## A light that flickers like the fire it stands in. Every fire has its own rhythm.

const DEPTH := 0.22

var _calm: float = 0.0
var _seed: float = 0.0


func _ready() -> void:
	_calm = light_energy
	_seed = randf() * 100.0
	# Scenery only: nothing to flicker for when the game runs without a picture.
	set_process(DisplayServer.get_name() != "headless")


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001 + _seed
	var wave := sin(t * 7.3) * 0.4 + sin(t * 12.1 + 1.7) * 0.3 + sin(t * 3.1 + 0.6) * 0.3
	light_energy = _calm * (1.0 + wave * DEPTH)
