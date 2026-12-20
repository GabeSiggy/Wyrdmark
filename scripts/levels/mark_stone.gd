class_name MarkStone
extends Interactable
## The Mark Stone (mark ladder spec L1): press E to pick the Mark for the dungeon portal beside it.
## Each press goes up by 1, wrapping from the highest unlocked Mark back to Mark 1.

## The portal this stone sets the Mark for. Its title is rewritten on each pick.
var portal: Portal = null
var dungeon_id: StringName = &"saltgrave"
var dungeon_title: String = "Saltgrave Barrow"
var _label: Label3D


func _ready() -> void:
	super._ready()
	use_radius = 3.0
	touch_radius = 0.0
	Greybox.pillar(self, 0.8, 2.6, Vector3.ZERO, Color(0.3, 0.28, 0.3))
	var glow := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.12, 1.2, 0.05)
	glow.mesh = box
	glow.position = Vector3(0, 1.5, 0.82)
	glow.material_override = Greybox.material(Color(0.95, 0.35, 0.3), 3.0)
	add_child(glow)
	_label = Greybox.label(self, "", Vector3(0, 3.6, 0), 30)
	_refresh()


func current_prompt(_player: Player) -> String:
	return "Pick Mark (now Mark %d of %d unlocked)" % [Game.picked_mark, Game.unlocked_mark(dungeon_id)]


func interact(_player: Player) -> void:
	Game.picked_mark = MarkLadder.next_mark(Game.picked_mark, Game.unlocked_mark(dungeon_id))
	Game.save_progress()
	_refresh()
	var affixes := Game.ladder.affixes_for(Game.picked_mark, Game.current_week())
	var names: Array[String] = []
	for a in affixes:
		names.append(Game.ladder.affix_name(a))
	Game.announce("%s, Mark %d: enemies %d%% health, %d%% damage.%s" % [dungeon_title, Game.picked_mark,
		roundi(Game.ladder.health_scale(Game.picked_mark) * 100.0), roundi(Game.ladder.damage_scale(Game.picked_mark) * 100.0),
		(" Affixes: " + ", ".join(names)) if not names.is_empty() else " No affixes."], Color(1.0, 0.55, 0.45))


func _refresh() -> void:
	Game.picked_mark = clampi(Game.picked_mark, 1, Game.unlocked_mark(dungeon_id))
	_label.text = "Mark Stone\nMark %d" % Game.picked_mark
	if portal != null:
		portal.set_title("%s (Mark %d)" % [dungeon_title, Game.picked_mark])
