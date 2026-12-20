extends Node
## Checks the spell queue and resting in the Training Yard.
##   godot --headless --path . -- --autotest=queue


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
	print("queued during cast: ", c.queued_index == 0)
	await wait(0.6)
	print("queued spell fired: ", c.slate.runes == [&"spark", &"tide"], " ", c.slate.runes)
	await wait(1.6)
	c.try_use(1)
	await wait(0.3)
	c.try_use(c.slot_of(&"thunderclap"))  # Thunderclap mid-cast, off the GCD
	print("interrupt fired mid-cast without stopping it: ", c.cooldowns.remaining(&"thunderclap") > 0.0, " still casting: ", c.casting != null)
	# Resting
	await wait(8.0)
	p.health = 3000.0
	c.mana = 20.0
	p.start_rest()
	print("resting: ", p.auras.has(&"resting"))
	await wait(3.0)
	print("health after 3s rest: ", int(p.health), " mana: ", int(c.mana))
	p.take_damage(100.0, &"physical", "test")
	print("damage stood you up: ", not p.auras.has(&"resting"))
	get_tree().quit()
