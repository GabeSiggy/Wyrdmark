extends Node
## Takes screenshots of the boss models and their tells (models spec V12).
## Needs a window, so run it without --headless:
##   godot --path . res://scenes/saltgrave_barrow.tscn -- --autotest=models
## Under --headless it still runs every tell once to catch script errors, but saves no pictures.
## Pictures go to user://screenshots/models/.

const ClassBot = preload("res://tests/class_bot.gd")

var shots_dir := "user://screenshots/models"
var cam: Camera3D


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	Game.debug_god_mode = true
	run.call_deferred()


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		print("tell ok ", name)
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots_dir, name])
	print("screenshot ", name)


func player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func boss_of(kind: Script) -> BossBase:
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if e.get_script() == kind:
			return e as BossBase
	return null


## Stand the player `dist` metres in front of the boss and freeze every boss timer.
func stage(b: BossBase, dist: float) -> void:
	var p := player()
	var spot := b.arena_center + Vector3(0, 0.3, dist)
	p.global_position = spot
	p.velocity = Vector3.ZERO
	# Bosses we left behind would re-engage while we stood in their arena; reset them now we're gone.
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if e is BossBase and e != b and (e as BossBase).is_engaged:
			(e as BossBase).reset_boss()
	b.global_position = Vector3(b.arena_center.x, b.global_position.y, b.arena_center.z - 2.0)
	b.engage()
	for k in b.timers.keys():
		b.timers[k] = 999.0
	b.face_toward(p.global_position)
	await wait(0.3)


## Point our own camera at the boss over the player's shoulder.
## side: metres to the right, back: metres behind the player, height: metres up.
func frame(b: BossBase, side: float, back: float, height: float, look_height: float) -> void:
	var p := player()
	var away := p.global_position - b.global_position
	away.y = 0.0
	away = away.normalized()
	var right := away.cross(Vector3.UP).normalized()
	cam.global_position = p.global_position + away * back + right * side + Vector3(0, height, 0)
	cam.look_at(b.global_position + Vector3(0, look_height, 0), Vector3.UP)


## V12: every trash type in two rows, at rest and then all winding up their specials.
func trash_lineup() -> void:
	var mo := boss_of(Morrigh)
	player().global_position = (boss_of(Hrafnkel) as BossBase).arena_center + Vector3(0, 0.5, 30)
	var ids := ["ebbwalker_raider", "ebbwalker_harpooner", "ebbwalker_tidecaller", "drowned_huscarl", "barrow_wight", "barrow_skeleton",
		"wight_keener", "runeward_sentinel", "kelp_strangler", "saltwyrm_hatchling", "skerry_crab", "hunt_ghost"]
	var base := mo.arena_center + Vector3(-8.0, 0.0, 8.0)
	var lineup: Array[Enemy] = []
	for i in ids.size():
		var e := Enemy.from_data(load("res://data/enemies/%s.tres" % ids[i]) as EnemyData)
		get_tree().current_scene.add_child(e)
		var row := i / 6
		e.global_position = base + Vector3((i % 6) * 3.2 + row * 1.6, 0.1, row * -4.0)
		e.face_toward(e.global_position + Vector3(0, 0, 10))
		e.process_mode = Node.PROCESS_MODE_DISABLED
		e.model.process_mode = Node.PROCESS_MODE_ALWAYS
		check_budget(ids[i], e.model, 60)
		lineup.append(e)
	cam.global_position = base + Vector3(8.0, 3.2, 9.5)
	cam.look_at(base + Vector3(8.0, 1.0, -2.0), Vector3.UP)
	await wait(0.6)
	await shot("trash_lineup")
	for e in lineup:
		(e.model as TrashModel).windup_special(1.5)
	await wait(1.3)
	await shot("trash_lineup_tells")
	# Close-ups: raider axe and harpooner draw.
	cam.global_position = base + Vector3(1.6, 1.7, 3.6)
	cam.look_at(base + Vector3(1.6, 1.2, 0.0), Vector3.UP)
	await shot("trash_ebbwalkers_tells")
	for e in lineup:
		(e.model as TrashModel).release_special()
	await wait(0.6)
	for e in lineup:
		e.queue_free()


## V13: the three class models side by side, at rest and casting.
func class_lineup() -> void:
	var mo := boss_of(Morrigh)
	var base := mo.arena_center + Vector3(-2.5, 0.0, 9.0)
	var holder := Node3D.new()
	get_tree().current_scene.add_child(holder)
	var models: Array[ClassModel] = []
	var classes: Array[StringName] = [&"barrow_knight", &"ogham_seer", &"stormcaller"]
	for i in classes.size():
		var m := ClassModel.new().build(classes[i], Game.class_look(classes[i]))
		holder.add_child(m)
		m.global_position = base + Vector3(i * 2.5, 0.0, 0.0)
		m.rotation.y = PI
		check_budget(String(classes[i]), m, 60)
		models.append(m)
	cam.global_position = base + Vector3(2.5, 1.6, 4.8)
	cam.look_at(base + Vector3(2.5, 1.0, 0.0), Vector3.UP)
	await wait(0.5)
	await shot("classes_rest")
	var swing := AbilityData.new()
	models[0].use_ability(swing)
	models[1].begin_cast()
	models[2].begin_cast()
	await wait(0.4)
	await shot("classes_casting")
	holder.queue_free()


## V3: count the shapes in a node and everything under it.
func count_meshes(n: Node) -> int:
	var c := 1 if n is MeshInstance3D else 0
	for ch in n.get_children():
		c += count_meshes(ch)
	return c


func check_budget(label: String, n: Node, limit: int) -> void:
	var c := count_meshes(n)
	print("%s: %d shapes (limit %d)" % [label, c, limit])
	if c > limit:
		errors.append("%s has %d shapes, over %d" % [label, c, limit])


var errors: Array[String] = []


func run() -> void:
	await wait(0.5)
	cam = Camera3D.new()
	cam.fov = 60.0
	get_tree().current_scene.add_child(cam)
	cam.make_current()
	for n in get_tree().current_scene.get_children():
		if n is Hud:
			(n as Hud).visible = false

	# Brannoc
	var br := boss_of(Brannoc) as Brannoc
	check_budget("Brannoc model", br.model, 60)
	check_budget("Morrigh model", boss_of(Morrigh).model, 60)
	check_budget("Hrafnkel model", boss_of(Hrafnkel).model, 60)
	await stage(br, 10.0)
	frame(br, -3.0, -4.0, 2.5, 2.8)
	await wait(0.5)
	await shot("brannoc_idle")
	br.timers[&"harpoon_volley"] = 0.0
	await wait(0.1)
	br.timers[&"harpoon_volley"] = 999.0
	await wait(1.9)
	frame(br, 3.0, 3.0, 3.0, 3.5)
	await shot("brannoc_harpoon_windup")
	await wait(1.05)
	await shot("brannoc_harpoon_throw")
	await wait(1.5)
	br.timers[&"hullsmash"] = 0.0
	await wait(0.1)
	br.timers[&"hullsmash"] = 999.0
	await wait(1.4)
	frame(br, 7.0, 3.0, 3.5, 3.2)
	await shot("brannoc_hullsmash_windup")
	await wait(1.5)
	frame(br, 6.0, 5.0, 3.0, 5.0)
	br.timers[&"wreck_toss"] = 0.0
	await wait(0.8)
	br.timers[&"wreck_toss"] = 999.0
	await shot("brannoc_wreck_toss")
	await wait(1.5)
	frame(br, -6.0, 3.0, 3.5, 2.8)
	br.timers[&"undertow"] = 0.0
	await wait(0.3)
	br.timers[&"undertow"] = 999.0
	await shot("brannoc_undertow")
	br.reset_boss()
	await wait(0.5)

	# Morrigh
	var mo := boss_of(Morrigh) as Morrigh
	await stage(mo, 10.0)
	frame(mo, -2.0, -5.0, 1.5, 2.6)
	await wait(0.5)
	await shot("morrigh_idle")
	var p := player()
	var start_dist := p.global_position.distance_to(mo.global_position)
	mo.timers[&"devour"] = 0.0
	await wait(0.1)
	mo.timers[&"devour"] = 999.0
	# V8: Devour pulls you in slowly, but a cast keeps going (Stormcaller's 2s Lightning Bolt).
	p.targeting.set_target(mo)
	var cast_started := ClassBot.use(p.combat, &"lightning_bolt")
	await wait(1.0)
	if cast_started and p.combat.casting == null:
		errors.append("Devour's pull interrupted a cast")
	print("devour cast still going: ", cast_started and p.combat.casting != null)
	cam.global_position = mo.arena_center + Vector3(9.0, 9.0, 15.0)
	cam.look_at(mo.global_position + Vector3(0, 1.5, 0), Vector3.UP)
	await shot("morrigh_devour_early")
	await wait(1.3)
	var pulled := start_dist - p.global_position.distance_to(mo.global_position)
	print("devour pulled the player %.1fm" % pulled)
	if pulled < 2.0:
		errors.append("Devour pulled only %.1fm" % pulled)
	for n in get_tree().current_scene.get_children():
		if n is DevourVortex:
			check_budget("Devour effect", n, 150)
	await shot("morrigh_devour_late")
	frame(mo, 2.0, -5.5, 1.0, 2.9)
	await wait(0.2)
	await shot("morrigh_devour_close")
	await wait(1.5)
	mo.reset_boss()
	await wait(0.5)

	# Hrafnkel
	var hr := boss_of(Hrafnkel) as Hrafnkel
	await stage(hr, 10.0)
	frame(hr, -3.0, -4.0, 4.0, 2.8)
	await wait(0.5)
	await shot("hrafnkel_idle")
	hr.timers[&"blade"] = 0.0
	await wait(0.1)
	hr.timers[&"blade"] = 999.0
	await wait(1.2)
	frame(hr, 3.0, -6.0, 3.0, 3.0)
	await shot("hrafnkel_blade_windup")
	await wait(1.5)
	frame(hr, -3.0, -6.0, 3.0, 3.2)
	(hr.model as HrafnkelModel).call_storm()
	await wait(0.3)
	await shot("hrafnkel_stormbrand")
	await wait(1.5)
	(hr.model as HrafnkelModel).raise_tide(2.5)
	await wait(1.5)
	await shot("hrafnkel_tidal_crown")
	# Co-op hook: every tell can be played by name.
	for pair in [[br, [&"windup_harpoon", &"throw_harpoons", &"windup_hullsmash", &"slam", &"toss_wreck", &"undertow_sweep"]],
			[mo, [&"devour_inhale", &"devour_snap", &"spit_back", &"hex_flick", &"gorge"]],
			[hr, [&"windup_blade", &"sweep_blade", &"call_storm", &"point_judgment", &"raise_tide", &"melee_swing", &"cancel"]]]:
		for id in pair[1]:
			if not (pair[0] as BossBase).model.play_tell(id, {"target": player(), "targets": [player().global_position], "seconds": 0.5}):
				errors.append("play_tell doesn't know %s" % id)
	if hr.model.play_tell(&"no_such_tell"):
		errors.append("play_tell accepted an unknown name")
	await wait(1.0)
	hr.reset_boss()
	await wait(0.3)
	await trash_lineup()
	await class_lineup()
	for e in errors:
		print("FAIL ", e)
	print("AUTOTEST DONE")
	get_tree().quit(1 if not errors.is_empty() else 0)
