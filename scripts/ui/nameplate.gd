class_name Nameplate
extends Label3D
## Your name, and your title if you picked one, floating above your head (cosmetics spec K19).


func _ready() -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = false
	fixed_size = false
	pixel_size = 0.004
	font_size = 44
	outline_size = 10
	outline_modulate = Color(0, 0, 0, 0.85)
	modulate = Color(0.95, 0.95, 1.0)
	position.y = 2.3
	_refresh()
	Cosmetics.look_changed.connect(_refresh)
	Cosmetics.unlocked.connect(func(_it: CosmeticItem) -> void: _refresh())


func _refresh() -> void:
	var t := Cosmetics.title_text()
	text = Cosmetics.look.char_name + ("\n<%s>" % t if t != "" else "")
