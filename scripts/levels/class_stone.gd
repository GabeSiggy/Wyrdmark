class_name ClassStone
extends Interactable
## A standing stone in the Training Yard: press E to play this class.
## A stand-in for a character screen (one class per character is the plan).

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


func current_prompt(player: Player) -> String:
	if Game.player_class == class_id:
		# Your own stone picks your party buff or curse (group roles spec G16).
		return "Party buff: %s (E to change)" % GroupBuffs.display_name(player.party_buff_id())
	return "Become a " + Game.class_title(class_id)


func interact(player: Player) -> void:
	if Game.player_class != class_id:
		Game.switch_class(class_id)
		return
	if player.in_combat():
		Game.announce("You can't change your party buff in combat.", Color(1.0, 0.5, 0.4))
		return
	var next := GroupBuffs.next_option(class_id, player.party_buff_id())
	Game.party_buff_choice[class_id] = next
	Game.save_progress()
	var d := GroupBuffs.data(next)
	Game.announce("%s: %s" % [d.display_name, d.description], Color(1.0, 0.85, 0.5))
