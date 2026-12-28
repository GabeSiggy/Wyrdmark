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
	Scenery.block_round(self, 0.7, 3.0, Vector3.ZERO)
	var s := Sculpt.new(hash(class_id) % 1000)
	s.cyl(1.35, 1.2, 0.1, Vector3.ZERO, Props.STONE.darkened(0.15), 9)
	Props.standing_stone(s, Vector3.ZERO, 3.2, 1.35, Props.STONE.lightened(0.03), "vows", color)
	# Each class leaves its own mark at the foot of its stone.
	match class_id:
		&"barrow_knight", &"wreck_captain":
			Props.sword(s, Vector3(0.55, 0.0, 0.75), 1.7, Vector3(-14, 0, -8))
			Props.candles(s, Vector3(-0.6, 0.05, 0.8), 4)
			Props.skull(s, Vector3(0.05, 0.08, 0.95), 10)
		&"ogham_seer":
			for i in 3:
				Props.mushroom(s, Vector3(-0.75 + i * 0.28, 0.05, 0.7 + (i % 2) * 0.2), 0.8, Color(0.66, 0.32, 0.2), color)
			Props.bush(s, Vector3(0.85, 0, 0.5), 0.4, Color(0.3, 0.45, 0.22))
			Props.basket(s, Vector3(0.3, 0.06, 0.95), Color(0.6, 0.6, 0.55), 0.6)
		_:
			for i in 5:
				var a := -0.9 + i * 0.45
				s.layer = Sculpt.Layer.GLOW if i % 2 == 0 else Sculpt.Layer.SOLID
				s.lathe([Vector2(0.12, 0), Vector2(0.09, 0.45), Vector2(0.0, 0.62 + (i % 2) * 0.3)], Vector3(sin(a) * 1.0, 0.05, cos(a) * 0.95), color if i % 2 == 0 else Color(0.5, 0.62, 0.72), 5, Vector3(12, 0, -sin(a) * 18.0))
			s.layer = Sculpt.Layer.SOLID
	s.commit(self)
	Greybox.label(self, Game.class_title(class_id), Vector3(0, 3.9, 0), 30)


func current_prompt(_player: Player) -> String:
	if Game.player_class == class_id:
		return "You are " + _with_article()
	return "Become " + _with_article()


func _with_article() -> String:
	var title := Game.class_title(class_id)
	return ("an " if title[0] in "AEIOU" else "a ") + title


func interact(_player: Player) -> void:
	if Game.player_class != class_id:
		Game.switch_class(class_id)
