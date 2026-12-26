class_name WeeklyBoard
extends Interactable
## A notice board: press E to see the week (goals, Wyrd Cache, gear track). WG9.
## Stands in the Training Yard until the hub town hosts it.

var panel: WeeklyPanel


func _ready() -> void:
	super._ready()
	use_radius = 3.5
	touch_radius = 0.0
	Scenery.block(self, Vector3(3.1, 3.0, 0.3), Vector3(0, 1.5, 0))
	var s := Sculpt.new(55)
	for x: float in [-1.45, 1.45]:
		s.box(Vector3(0.2, 3.1, 0.2), Vector3(x, 1.55, -0.12), Props.DARK_WOOD, Vector3.ZERO, Vector2(0.8, 0.8))
	for i in 5:
		s.box(Vector3(2.9, 0.38, 0.1), Vector3(0, 1.1 + i * 0.4, 0), s.vary(Props.WOOD, 0.12))
	Props.gable_roof(s, Vector3(0, 3.0, 0), Vector3(3.7, 0.5, 1.1), Props.DARK_WOOD.lightened(0.05), false)
	# Pinned notes, one with a wax seal.
	for i in 6:
		var at := Vector3(-0.9 + (i % 3) * 0.9 + s.rng.randf_range(-0.08, 0.08), 2.4 - (i / 3) * 0.8, 0.07)
		s.box(Vector3(0.58, 0.62, 0.015), at, Color(0.88, 0.8, 0.62), Vector3(0, 0, s.rng.randf_range(-7, 7)))
		for l in 4:
			s.box(Vector3(0.4 - (l % 2) * 0.1, 0.025, 0.01), at + Vector3(-0.02, 0.18 - l * 0.09, 0.012), Color(0.35, 0.27, 0.2))
		s.ball(Vector3.ONE * 0.04, at + Vector3(0, 0.26, 0.02), Color(0.65, 0.15, 0.12) if i % 2 == 0 else Props.IRON, 0.0, 0)
	s.commit(self)
	Greybox.label(self, "WEEKLY BOARD", Vector3(0, 3.2, 0), 40)
	panel = WeeklyPanel.new()
	add_child(panel)


func current_prompt(_player: Player) -> String:
	if panel.is_open():
		return "Close the Weekly Board"
	return "Read the Weekly Board" + ("  (cache ready!)" if Game.weekly.cache_ready() else "")


func interact(_player: Player) -> void:
	if panel.is_open():
		panel.close()
	else:
		panel.open()


func _process(delta: float) -> void:
	super._process(delta)
	var p := get_player()
	if panel.is_open() and (p == null or flat_distance(p.global_position) > use_radius + 1.5):
		panel.close()
