extends Node
## Real Training Yard. Run with --class=grief_binder and optional --write-movie.
var failures := 0
var c: GriefBinderCombat

func _ready() -> void:
	run.call_deferred()

func check(ok: bool, what: String) -> void:
	print(("ok " if ok else "FAIL ") + what)
	if not ok:
		failures += 1

func cast(id: StringName) -> void:
	check(c.try_use(c.slot_of(id)), "cast " + String(id))

func pause() -> void:
	await get_tree().create_timer(1.75).timeout

func run() -> void:
	await get_tree().create_timer(.8).timeout
	var p := get_tree().get_first_node_in_group(&"player") as Player
	c = p.combat as GriefBinderCombat
	if c == null:
		get_tree().quit(1)
		return
	p.global_position = Vector3(-22,.1,0)
	p.camera_yaw = 0
	p.camera_pitch = -.15
	await pause()
	var e := p.targeting.aimed_enemy()
	if e == null:
		printerr("FAIL no dummy")
		get_tree().quit(1)
		return
	p.health = p.max_health * .2
	check(not c.try_use(c.slot_of(&"cut_the_thread")), "GB3 no free cut")
	cast(&"kindly_hex")
	await pause()
	check(c.linked(p), "GB1 self link")
	cast(&"bitter_hex")
	await pause()
	check(not c.try_use(c.slot_of(&"toll_the_bell")), "GB3 need grief")
	var ally := get_tree().get_first_node_in_group(&"allies") as TrainingAlly
	ally.health = ally.max_health * .25
	c._link(ally)
	var partner_hp := ally.health
	var hp := p.health
	cast(&"black_needle")
	check(ally.health > partner_hp, "GB1 same hit heals the linked training partner")
	check(p.health > hp and e.auras.value(c.malice) == 1, "GB1 Needle heals and charges")
	await pause()
	e.auras.apply(&"malice_987", 20, 2)
	p.auras.apply(&"mercy_987", 20, .2)
	hp = p.health
	c._red_return(e, 500)
	c._red_return(e, 500)
	check(is_equal_approx(p.health - hp, 100.0), "GB2 personal return once")
	cast(&"toll_the_bell")
	check(e.auras.has(c.malice) and e.auras.value(c.malice) == 0, "GB3 keep curse")
	await pause()
	cast(&"last_rites")
	check(not e.auras.has(c.malice) and e.auras.value(&"malice_987") == 2, "GB3 remove only own curse")
	await pause()
	cast(&"cut_the_thread")
	check(not c.linked(p), "GB3 consume Mercy")
	p.health = p.max_health * .1
	check(not c.try_use(c.slot_of(&"blood_offering")), "GB4 no lethal offering")
	cast(&"mourning_veil")
	check(c.damage_taken_multiplier() < 1, "GB4 veil")
	ally.health = ally.max_health * .25
	partner_hp = ally.health
	p.health = p.max_health * .8
	hp = p.health
	cast(&"blood_offering")
	check(p.health < hp and ally.health > partner_hp, "GB4 offering trades life")
	await pause()
	cast(&"thorn_choir")
	check(e.auras.has(c.malice), "GB1 spread curse")
	cast(&"hush")
	await pause()
	cast(&"thread_the_circle")
	cast(&"widows_step")
	c.on_player_died()
	check(not c.linked(ally) and not e.auras.has(c.malice), "GB4 death clears links")
	print("Binder failures ", failures)
	get_tree().quit(failures)
