extends Node
## Checks Hrafnkel's Unwriting soft wipe and the bag.
##   godot --headless --path . res://scenes/saltgrave_barrow.tscn -- --autotest=unwriting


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
	print("unwritten ", h.unwritten, " runestone active ", h.runestone.active)
	var ghosts := func() -> int:
		var n := 0
		for e in p.targeting.alive_enemies():
			if e is Enemy and (e as Enemy).data.id == &"hunt_ghost":
				n += 1
		return n
	print("ghosts after 2s: ", ghosts.call())
	await wait(11.0)
	print("ghosts after 13s: ", ghosts.call(), " (waves 1+2+3 minus any that faded)")
	h.health = 1.0
	p.combat.deal_damage(h, 1000.0, &"lightning", null, "test")
	await wait(1.0)
	print("dead ", h.is_dead, " bag items before ", bag_before, " after ", Game.bag.used())
	get_tree().quit()
