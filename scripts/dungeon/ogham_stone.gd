class_name OghamStone
extends Interactable
## One standing stone of the Stonecircle event.

var index: int = 0
var circle: StoneCircle
var _rune: MeshInstance3D
var _lit: bool = false


func _ready() -> void:
	super._ready()
	host_only = true
	touch_radius = 1.8
	Greybox.pillar(self, 0.7, 3.2, Vector3.ZERO, Color(0.42, 0.44, 0.46))
	_rune = MeshInstance3D.new()
	# A carved band around the stone that glows when the stone "speaks".
	var m := CylinderMesh.new()
	m.top_radius = 0.66
	m.bottom_radius = 0.68
	m.height = 0.4
	_rune.mesh = m
	_rune.material_override = Greybox.material(Color(0.2, 0.25, 0.22))
	_rune.position = Vector3(0, 2.0, 0)
	add_child(_rune)


func flash(color: Color, seconds: float) -> void:
	_rune.material_override = Greybox.material(color, 4.0)
	await get_tree().create_timer(seconds).timeout
	if is_instance_valid(self):
		_rune.material_override = Greybox.material(Color(0.5, 1.0, 0.6), 2.0) if _lit else Greybox.material(Color(0.2, 0.25, 0.22))


func set_lit(on: bool) -> void:
	_lit = on
	_rune.material_override = Greybox.material(Color(0.5, 1.0, 0.6), 2.0) if on else Greybox.material(Color(0.2, 0.25, 0.22))


func on_touch(_p: Player) -> void:
	if circle != null:
		circle.on_stone_touched(index)
