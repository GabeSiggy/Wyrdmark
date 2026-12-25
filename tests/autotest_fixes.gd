extends Node
## Checks three playtest fixes in the real dungeon scene. Run with:
##   godot --headless --path . res://scenes/saltgrave_barrow.tscn -- --autotest=fixes --fixed-fps 60
## C25: Riptide covers its distance and stops (no ice slide).
## D38: Brannoc's walls seal only the entrance and exit, and hold you in.
## D39: F11 past an engaged Brannoc stops his pulls; you stay where the skip put you.

var _failures: int = 0


func _ready() -> void:
	Game.debug_god_mode = true
	run.call_deferred()


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func run() -> void:
	await wait(1.0)
	var p := get_tree().get_first_node_in_group(&"player") as Player
	var level := get_tree().current_scene
	var dungeon_run := level.get_node("DungeonRun") as DungeonRun
	var brannoc: Brannoc = null
	for n in level.get_children():
		if n is Brannoc:
			brannoc = n
	# C25 dash: 10m along an open floor, then stop. A pack member in the way would block it.
	for e in p.targeting.alive_enemies():
		if e is Enemy:
			e.collision_layer = 0
	p.global_position = Vector3(0, 0.3, -20)
	await wait(0.5)
	var start := p.global_position
	var riptide := load("res://data/abilities/stormcaller/riptide.tres") as AbilityData
	p.dash(Vector3(0, 0, -1), riptide.dash_distance, riptide.dash_seconds)
	await wait(0.5)
	var after_dash := p.global_position
	await wait(1.0)
	var moved := Vector2(after_dash.x - start.x, after_dash.z - start.z).length()
	var slid := Vector2(p.global_position.x - after_dash.x, p.global_position.z - after_dash.z).length()
	check(absf(moved - riptide.dash_distance) < 1.5, "C25 Riptide moved %.1fm (wants %.0fm)" % [moved, riptide.dash_distance])
	check(slid < 0.1, "C25 no slide after the dash (%.2fm)" % slid)
	# D38 walls: walk into Brannoc's room and start the fight.
	p.global_position = Vector3(0, 0.3, -70)
	await wait(0.5)
	check(brannoc.is_engaged, "Brannoc engages when you walk in")
	check(brannoc._walls.size() == 2, "D38 two walls (entrance and exit), got %d" % brannoc._walls.size())
	for w in brannoc._walls:
		check(absf(w.global_position.z + 50.0) < 0.1 or absf(w.global_position.z + 96.0) < 0.1, "D38 wall sits in a doorway (z %.0f)" % w.global_position.z)
	# Try to dash out through the entrance.
	p.global_position = Vector3(0, 0.3, -53)
	await wait(0.2)
	p.dash(Vector3(0, 0, 1), 10.0, 0.25)
	await wait(0.8)
	check(p.global_position.z < -50.0, "D38 the entrance wall holds you in (z %.1f)" % p.global_position.z)
	# D39: skip while the fight is on.
	p.global_position = Vector3(0, 0.3, -70)
	await wait(0.3)
	dungeon_run.current_section = 1
	dungeon_run.skip_section()
	var landed := p.global_position
	await wait(4.0)
	check(brannoc.is_dead and not brannoc.is_engaged, "D39 skipping takes Brannoc out of the run")
	check(brannoc._walls.is_empty(), "D39 his walls come down")
	check(p.global_position.z < -96.0 and p.global_position.distance_to(landed) < 2.0, "D39 nothing drags you back (z %.1f)" % p.global_position.z)
	print("\nfixes autotest: %d failed" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)
