class_name HubPortal
extends Portal
## A portal in Runewick's Portal Circle (hub spec H5, H6). A portal whose scene doesn't exist
## yet stays dark and says it isn't open, so the circle can show what's coming.

## The portal only opens when this scene file exists ("" = always open).
@export var needs_scene: String = ""
@export var closed_text: String = "not open yet"


func is_open() -> bool:
	return needs_scene == "" or ResourceLoader.exists(needs_scene)


func _ready() -> void:
	if not is_open():
		color = Color(0.12, 0.12, 0.15)
	super._ready()


func current_prompt(p: Player) -> String:
	if not is_open():
		return "%s: %s" % [title, closed_text]
	return super.current_prompt(p)


func interact(p: Player) -> void:
	if not is_open():
		Game.announce("%s is %s." % [title, closed_text], Color(0.8, 0.8, 0.9))
		return
	super.interact(p)
