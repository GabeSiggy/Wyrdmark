class_name ClassStone
extends Interactable
## A standing stone in Runewick: press E and your character becomes this class (character-select CH9).
## For testing: one class per character is the plan.

var class_id: StringName = &"stormcaller"
var color: Color = Color(0.6, 0.8, 1.0)


func _ready() -> void:
	super._ready()
	use_radius = 3.0
	touch_radius = 0.0
	Greybox.pillar(self, 0.7, 3.0, Vector3.ZERO, Color(0.45, 0.47, 0.5))
	var glow := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.9, 0.25, 0.9)
	glow.mesh = box
	glow.position.y = 3.15
	glow.material_override = Greybox.material(color, 2.5)
	add_child(glow)
	Greybox.label(self, Game.class_title(class_id), Vector3(0, 3.9, 0), 30)


func current_prompt(_player: Player) -> String:
	if Game.player_class == class_id:
		return "You are a " + Game.class_title(class_id)
	return "Become a " + Game.class_title(class_id)


func interact(_player: Player) -> void:
	if Game.player_class != class_id:
		Game.switch_class(class_id)
