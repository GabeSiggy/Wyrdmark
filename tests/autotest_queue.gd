extends Node
## Checks the spell queue and resting in the Training Yard.
##   godot --headless --path . -- --autotest=queue


var failures: int = 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ready() -> void:
	go.call_deferred()


func go() -> void:
	await wait(0.5)
	var p := get_tree().get_first_node_in_group(&"player") as Player
	var c := p.combat
	p.global_position = Vector3(0, 0.3, 2)
	await wait(0.3)
	p.targeting.tab_target()
	c.try_use(1)  # Lightning Bolt, 2s cast
	await wait(1.7)
	c.try_use(0)  # Drench pressed 0.3s before the cast ends
	check(c.queued_index == 0, "a spell pressed late in a cast is queued")
	await wait(0.6)
	check(c.slate.runes == [&"spark", &"tide"], "the queued spell fires after the cast %s" % [c.slate.runes])
	await wait(1.6)
	c.try_use(1)
	await wait(0.3)
	c.try_use(c.slot_of(&"thunderclap"))  # Thunderclap mid-cast, off the GCD
	check(c.cooldowns.remaining(&"thunderclap") > 0.0 and c.casting != null, "the interrupt fires mid-cast without stopping the cast")
	# Resting
	await wait(8.0)
	p.health = 3000.0
	c.mana = 20.0
	p.start_rest()
	check(p.auras.has(&"resting"), "resting starts")
	await wait(3.0)
	check(p.health > 3000.0 and c.mana > 20.0, "3s of rest restores health (%d) and mana (%d)" % [int(p.health), int(c.mana)])
	p.take_damage(100.0, &"physical", "test")
	check(not p.auras.has(&"resting"), "taking damage stands you up")
	get_tree().quit(1 if failures > 0 else 0)
