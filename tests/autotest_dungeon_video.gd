extends "res://tests/autotest_dungeon.gd"
## The dungeon autotest with the controls panel hidden and a caption, for recording:
##   godot --path . res://scenes/saltgrave_barrow.tscn --write-movie run.avi --fixed-fps 30 -- --autotest=dungeon_video


func _ready() -> void:
	super._ready()
	var label := Label.new()
	label.text = "Self-playing test bot: god mode, damage x4, teleports between fights"
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color(1, 0.8, 0.4))
	label.position = Vector2(560, 125)
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.add_child(label)
	add_child(layer)


func shot(_name: String) -> void:
	pass
