class_name FourSpellsStone
extends Interactable
## The Four Spells stone in the Training Yard: press E to swap between the twelve-key bar and the
## four-spell trial (specs/four-spells FS1). It reloads the yard, and a restart is always twelve keys.

const GLOW := Color(0.55, 0.85, 1.0)


func _ready() -> void:
	super._ready()
	use_radius = 3.0
	touch_radius = 0.0
	Scenery.block_round(self, 0.7, 2.6, Vector3.ZERO)
	var s := Sculpt.new(41)
	Props.standing_stone(s, Vector3.ZERO, 2.8, 1.5, Color(0.34, 0.35, 0.37))
	# Four cuts side by side and one long stroke under them: four spells and a step.
	s.layer = Sculpt.Layer.GLOW
	var z := 0.5
	for i in 4:
		var x := (i - 1.5) * 0.26
		s.quad(Vector3(x - 0.045, 1.35, z), Vector3(x + 0.045, 1.35, z), Vector3(x + 0.045, 1.8, z - 0.06), Vector3(x - 0.045, 1.8, z - 0.06), GLOW)
	s.quad(Vector3(-0.5, 1.05, z), Vector3(0.5, 1.13, z), Vector3(0.5, 1.19, z), Vector3(-0.5, 1.11, z), GLOW)
	s.layer = Sculpt.Layer.SOLID
	Props.candles(s, Vector3(-0.6, 0, 0.8), 4)
	s.commit(self)
	Greybox.label(self, "Four Spells (trial)", Vector3(0, 3.5, 0), 30)


func current_prompt(_player: Player) -> String:
	if Net.is_online():
		return "The four-spell trial is for playing alone"
	return "Go back to the full bar" if FourSpells.on else "Try four spells and a movement ability"


func interact(_player: Player) -> void:
	if not Net.is_online():
		Game.toggle_four_spells()
