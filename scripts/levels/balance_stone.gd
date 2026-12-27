class_name BalanceStone
extends Interactable
## The Balance Stone in the Training Yard: press E to swap between the normal class and its trial
## version (balance-knight spec BK10). Only classes with a trial can use it.

const GOLD := Color(0.95, 0.82, 0.5)


func _ready() -> void:
	super._ready()
	use_radius = 3.0
	touch_radius = 0.0
	Scenery.block_round(self, 0.7, 2.6, Vector3.ZERO)
	# A standing stone with a balance cut into it.
	var s := Sculpt.new(77)
	Props.standing_stone(s, Vector3.ZERO, 2.8, 1.5, Color(0.36, 0.35, 0.34))
	s.layer = Sculpt.Layer.GLOW
	var z := 0.5
	s.quad(Vector3(-0.03, 0.8, z), Vector3(0.03, 0.8, z), Vector3(0.03, 1.95, z - 0.08), Vector3(-0.03, 1.95, z - 0.08), GOLD)
	s.quad(Vector3(-0.42, 1.72, z - 0.05), Vector3(0.42, 1.92, z - 0.07), Vector3(0.42, 1.98, z - 0.07), Vector3(-0.42, 1.78, z - 0.05), GOLD)
	s.quad(Vector3(-0.56, 1.3, z), Vector3(-0.28, 1.3, z), Vector3(-0.24, 1.38, z), Vector3(-0.6, 1.38, z), Color(0.85, 0.82, 0.7))
	s.quad(Vector3(0.28, 1.5, z), Vector3(0.56, 1.5, z), Vector3(0.6, 1.58, z), Vector3(0.24, 1.58, z), Color(0.85, 0.15, 0.2))
	s.layer = Sculpt.Layer.SOLID
	Props.candles(s, Vector3(0.6, 0, 0.8), 4)
	s.commit(self)
	Greybox.label(self, "Balance Stone (trial)", Vector3(0, 3.5, 0), 30)


func current_prompt(_player: Player) -> String:
	var d := ClassData.of(Game.player_class)
	if d.trial_script == null:
		return "Only the Barrow Knight has a trial version"
	return "Go back to the normal " + d.title if Game.class_trial else "Try the " + d.trial_title


func interact(_player: Player) -> void:
	if ClassData.of(Game.player_class).trial_script != null:
		Game.toggle_class_trial()
