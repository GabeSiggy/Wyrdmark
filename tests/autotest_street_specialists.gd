extends "res://tests/autotest_street_watch.gd"

func begin() -> void:
	await get_tree().create_timer(0.45).timeout
	var group: Pack
	for candidate in get_tree().get_nodes_in_group(&"packs"):
		if candidate.pack_name == "The Streets 8":
			group = candidate
	if not group or group.members().size() != 15:
		print("FAIL expected 15 on Ring Street")
		get_tree().quit(1)
		return
	var p := Net.local_player()
	var bell: Enemy
	var rot: Enemy
	var hook: Enemy
	var heavies := 0
	for unit: Enemy in group.members():
		unit.set_process(false)
		if unit.is_heavy():
			heavies += 1
		match unit.data.id:
			&"rotbelly": rot = unit
			&"bellringer": bell = unit
			&"ebbwalker_harpooner": hook = unit
	check(heavies == 2 and bell != null and rot != null and hook != null,"two heavies and three specialists")
	if bad:
		get_tree().quit(1)
		return
	bell.engage()
	bell._do_special(p)
	check(bell.interrupt(),"interruptible toll")
	bell._tick_cast(4.0)
	check(group.members().size() == 15,"no wave after interrupt")
	bell.auras.remove(&"locked_out")
	for attempt in 3:
		bell._do_special(p)
		bell._tick_cast(4.0)
		check(group.members().size() == mini(17+attempt*2,19),"two Wreckers per call, two waves max")
	for i in range(15,19):
		var add := group.members()[i]
		check(add.in_combat and add.max_health == group.members()[0].max_health and add.health == add.max_health,"engaged street-scaled reinforcement")
		add.set_process(false)
	p.global_position = rot.global_position + Vector3(0,0,2)
	hook._do_special(p)
	check(hook._active_telegraph.contains(p.global_position),"hook targets current lane")
	check(not hook._active_telegraph.contains(p.global_position + hook._active_telegraph.global_basis.x*5),"sidestep clears lane")
	rot._do_special(p)
	var warning := rot._active_telegraph
	check(rot.is_casting() and warning != null,"swelling before rupture")
	rot.kill()
	check(not warning.on_done.is_valid(),"killing Rotbelly cancels the pool")
	for i in 18:
		group.members()[i].kill()
	check(not group.is_cleared,"last reinforcement holds pack open")
	group.members()[18].kill()
	check(group.is_cleared,"clear includes all reinforcements")
	print("PASS specialists" if bad == 0 else "FAIL specialists")
	get_tree().quit(1 if bad else 0)
