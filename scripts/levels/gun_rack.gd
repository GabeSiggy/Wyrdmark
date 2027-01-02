class_name GunRack
extends Interactable
## The rack in the Training Yard where Stephen's Reiver swaps one long gun for two (specs/stephens-reiver SR9).
## It loads the yard again.


func _ready() -> void:
	super._ready()
	use_radius = 3.0
	touch_radius = 0.0
	Scenery.block(self, Vector3(1.8, 1.6, 0.5), Vector3(0, 0.8, 0))
	var s := Sculpt.new(9)
	for side: float in [-1, 1]:
		s.box(Vector3(0.1, 1.5, 0.12), Vector3(side * 0.85, 0.75, 0), ReiverKit.WOOD)
	for y: float in [0.45, 1.15]:
		s.box(Vector3(1.8, 0.1, 0.1), Vector3(0, y, 0), ReiverKit.WOOD)
	s.commit(self)
	var two := StephensReiverCombat.two_guns()
	for i in 1 if two else 2:
		var g := MeshInstance3D.new()
		g.mesh = ReiverKit.gun(not two)
		g.position = Vector3(0 if two else i * 0.5 - 0.25, 0.55, 0.12)
		g.rotation_degrees = Vector3(82, 0, 0)
		add_child(g)
	Greybox.label(self, "Gun rack", Vector3(0, 2.4, 0), 30)


func current_prompt(_player: Player) -> String:
	return "Take the one long gun (sniper)" if StephensReiverCombat.two_guns() else "Take two guns (Fury Warrior)"


func interact(_player: Player) -> void:
	Game.set_four_variant(&"" if StephensReiverCombat.two_guns() else &"fury")
