class_name OghamStone
extends Interactable
## One standing stone of the Stonecircle event.

var index: int = 0
var circle: StoneCircle
var _rune: MeshInstance3D
var _lit: bool = false
## The last flash, for friends' copies: how many so far, its colour and its length.
var _flashes: int = 0
var _flash_color: Color = Color.WHITE
var _flash_seconds: float = 0.0


func _ready() -> void:
	super._ready()
	host_only = true
	Net.things.register(self, &"ogham_stone")
	touch_radius = 1.8
	Scenery.block_round(self, 0.7, 3.2, Vector3.ZERO)
	var body := Sculpt.new(100 + index)
	Props.standing_stone(body, Vector3.ZERO, 3.6, 1.35, Props.STONE.lerp(Props.MOSS, 0.12))
	body.commit(self)
	_rune = MeshInstance3D.new()
	# A carved band and an Ogham line on each side that glow when the stone "speaks".
	var carving := Sculpt.new(110 + index)
	carving.floor_dark = 0.0
	for side in 4:
		carving.begin(Vector3.ZERO, side * 90.0)
		var wide := side % 2 == 0
		RuneShapes.ogham(carving, Vector3(0, 0.8, 0.45 if wide else 0.7), 2.0, Color.WHITE, 0.3 if wide else 0.16)
		carving.box(Vector3(1.32 if wide else 0.86, 0.14, 0.05), Vector3(0, 2.05, 0.41 if wide else 0.64), Color.WHITE)
		carving.end()
	_rune.mesh = carving.mesh()
	_rune.material_override = Greybox.material(Color(0.2, 0.25, 0.22))
	add_child(_rune)


func flash(color: Color, seconds: float) -> void:
	_flashes += 1
	_flash_color = color
	_flash_seconds = seconds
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


func net_info() -> Dictionary:
	return {"lit": _lit, "flashes": _flashes, "color": _flash_color, "seconds": _flash_seconds}


func apply_net_info(info: Dictionary) -> void:
	if info["lit"] != _lit:
		set_lit(info["lit"])
	if info["flashes"] != _flashes:
		flash(info["color"], info["seconds"])
		_flashes = info["flashes"]
