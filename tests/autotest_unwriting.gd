extends Node
## Checks Hrafnkel's Unwriting soft wipe and the bag.
##   godot --headless --path . res://scenes/saltgrave_barrow.tscn -- --autotest=unwriting


var failures: int = 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ready() -> void:
	Game.debug_god_mode = true
	go.call_deferred()


func go() -> void:
	await wait(0.5)
	var p := get_tree().get_first_node_in_group(&"player") as Player
	var run := get_tree().get_first_node_in_group(&"dungeon_run") as DungeonRun
	var h := run.bosses[2] as Hrafnkel
	var bag_before := Game.bag.used()
	p.global_position = h.arena_center + Vector3(0, 0.5, 6)
	await wait(1.0)
	h.health = h.max_health * 0.34
	await wait(1.0)
	print("phase ", h.phase)
	await wait(77.0)
	check(h.unwritten and not h.runestone.active, "the Unwriting happens when the name isn't carved in time")
	var ghosts := func() -> int:
		var n := 0
		for e in p.targeting.alive_enemies():
			if e is Enemy and (e as Enemy).data.id == &"hunt_ghost":
				n += 1
		return n
	var first_wave: int = ghosts.call()
	check(first_wave >= 1, "the first Hunt wave comes (%d ghosts)" % first_wave)
	await wait(11.0)
	var later: int = ghosts.call()
	check(later > first_wave, "the Hunt grows with each wave (%d ghosts)" % later)
	h.health = 1.0
	p.combat.deal_damage(h, 1000.0, &"lightning", null, "test")
	await wait(1.0)
	check(h.is_dead, "he can still be killed after the Unwriting")
	check(Game.bag.used() > bag_before, "the kill still drops loot")
	get_tree().quit(1 if failures > 0 else 0)
