class_name WeeklyBoard
extends Interactable
## A notice board: press E to see the week (goals, Wyrd Cache, gear track). WG9.
## Stands in the Training Yard until the hub town hosts it.

var panel: WeeklyPanel


func _ready() -> void:
	super._ready()
	use_radius = 3.5
	touch_radius = 0.0
	var wood := Color(0.42, 0.3, 0.18)
	Greybox.pillar(self, 0.18, 2.6, Vector3(-1.3, 0, 0), wood)
	Greybox.pillar(self, 0.18, 2.6, Vector3(1.3, 0, 0), wood)
	Greybox.box(self, Vector3(3.0, 1.6, 0.15), Vector3(0, 1.9, 0), Color(0.5, 0.38, 0.22))
	Greybox.box(self, Vector3(2.6, 1.2, 0.05), Vector3(0, 1.9, 0.1), Color(0.85, 0.8, 0.65))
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
