extends Node
## Plays Runewick by itself (hub spec HT7): visits every station, buys, sells, salvages,
## learns and enchants, runs a short dummy trial, checks the closed portal, and saves
## screenshots to user://screenshots.
## Run with:  godot --path . res://scenes/runewick.tscn -- --autotest=hub
## (add --headless to only run the checks). Exit code 0 = every check passed.

const ClassBot = preload("res://tests/class_bot.gd")

var shots_dir := "user://screenshots"
var _fails: int = 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	Game.debug_god_mode = true
	run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fails += 1


func shot(shot_name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots_dir, shot_name])
	print("screenshot ", shot_name)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func find(script_class: String) -> Array[Node]:
	var out: Array[Node] = []
	for n in get_tree().current_scene.get_children():
		var s := n.get_script() as Script
		if s != null and s.get_global_name() == script_class:
			out.append(n)
	return out


## All the text a window shows.
func _text_in(n: Node) -> String:
	var out := ""
	for c in n.find_children("*", "", true, false):
		if c is Label or c is RichTextLabel:
			out += str(c.get(&"text")) + "\n"
	return out


## Stands the player in front of a node (on its +Z side) facing it.
func go_to(n: Node3D, dist: float = 3.0, side: Vector3 = Vector3(0, 0, 1)) -> void:
	var p := player()
	p.global_position = n.global_position + side * dist + Vector3(0, 0.3, 0)
	p.velocity = Vector3.ZERO
	var to := n.global_position - p.global_position
	p.camera_yaw = atan2(-to.x, -to.z)
	p.rotation.y = p.camera_yaw
	await wait(0.4)


## H24 and H25: they move by themselves on feet that stay put, and are light enough.
func _check_person(who: NpcModel, place: String) -> void:
	var triangles := 0
	for piece: MeshInstance3D in who.find_children("*", "MeshInstance3D", true, false):
		for i in piece.mesh.get_surface_count():
			triangles += (piece.mesh as ArrayMesh).surface_get_array_index_len(i) / 3
	check(triangles > 0 and triangles <= 300000, "H25 the %s model has %d triangles, at most 300000" % [place, triangles])
	check(who.fidgets().size() >= 2, "H24 the %s person has gestures of their own" % place)
	var idle := who.player.get_animation(&"stand/idle")
	var skeleton := who.head_look.get_skeleton()
	who.player.play(&"stand/idle", 0.0)
	who.player.advance(1.0)
	var hips := Vector2(INF, -INF)
	var slide := 0.0
	var start: Dictionary[String, Vector3] = {}
	for step in 32:
		who.player.seek(idle.length * step / 32.0, true)
		var x := skeleton.get_bone_global_pose(skeleton.find_bone("hips")).origin.x
		hips = Vector2(minf(hips.x, x), maxf(hips.y, x))
		for foot: String in ["foot_l", "foot_r"]:
			var at := skeleton.get_bone_global_pose(skeleton.find_bone(foot)).origin
			slide = maxf(slide, at.distance_to(start.get_or_add(foot, at)))
	check(hips.y - hips.x > 0.02, "H24 the %s person shifts their weight (%.3f m)" % [place, hips.y - hips.x])
	check(slide < 0.01, "H24 the feet of the %s person stay put (%.4f m)" % [place, slide])
	who.fidget()
	check(String(who.player.current_animation).begins_with("stand/fidget"), "H24 the %s person makes a gesture" % place)


func _text_in_prompt(class_label: String) -> bool:
	for stone in find("ClassStone"):
		var said := str(stone.call(&"current_prompt", player()))
		if said.contains(class_label):
			return said.contains("an " + class_label)
	return false


func _tap(action: StringName) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await wait(0.1)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await wait(0.1)


## WG2.5: a full bag stays on the screen, scrolls, shrinks again, and Esc closes it.
func _check_bag() -> void:
	var kept: Array[Dictionary] = Game.bag.items.duplicate(true)
	while Game.bag.free_slots() > 0:
		Game.bag.add({"kind": "gear", "name": "Undertow Coil Bracers", "rarity": "Blue", "slot": "Hands", "item_level": 100, "stats": "+31 Haste, +12 Crit"})
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	var bag_panel: Control = hud.get(&"_bag")
	# Without a window the screen is a tall square, which hides the problem.
	var window_size := get_window().size
	get_window().size = Vector2i(1600, 900)
	await wait(0.1)
	await _tap(&"toggle_bag")
	var screen := hud.get_viewport().get_visible_rect()
	check(bag_panel.visible and screen.encloses(bag_panel.get_global_rect()), "WG2.5 a full bag fits on the screen")
	var bar := (hud.get(&"_bag_scroll") as ScrollContainer).get_v_scroll_bar()
	check(bar.max_value > bar.page, "WG2.5 the rest of a full bag is reached by scrolling (%d of %d, screen %d)" % [bar.page, bar.max_value, screen.size.y])
	var tall := bag_panel.size.y
	Game.bag.items.assign(kept)
	hud.call(&"_refresh_bag")
	await wait(0.2)
	check(bag_panel.size.y < tall, "WG2.5 the bag window shrinks again with fewer items")
	await _tap(&"clear_target")
	check(not bag_panel.visible and not Settings.is_menu_open(), "WG2.5 Esc closes the bag, not opens the menu")
	# WG2.6: loot never hides behind the Tally. (The results screen's fit is checked in autotest_dungeon.)
	var tally: Label = hud.get(&"_slate_hint")
	hud.show_loot("Vow Dust x2\n".repeat(8))
	await wait(0.2)
	var loot_panel: Control = hud.get(&"_loot")
	check(loot_panel.get_global_rect().end.y <= tally.global_position.y, "WG2.6 the loot window ends above the Tally (%d, %d)" % [loot_panel.get_global_rect().end.y, tally.global_position.y])
	get_window().size = window_size


## S33: the space bar in a text box types a space, the character stays on the ground.
func _check_typing() -> void:
	var p := player()
	var box := LineEdit.new()
	get_tree().current_scene.add_child(box)
	box.grab_focus()
	await wait(0.3)
	var ground := p.global_position.y
	Input.action_press(&"jump")
	await wait(0.2)
	check(p.global_position.y < ground + 0.1, "S33 typing in a text box doesn't make the character jump")
	Input.action_release(&"jump")
	box.free()
	await wait(0.2)
	Input.action_press(&"jump")
	await wait(0.2)
	check(p.global_position.y > ground + 0.1, "S33 the character jumps again once the text box is gone")
	Input.action_release(&"jump")
	await wait(0.8)


## TC1 to TC8: the compass in the real town.
func check_compass(p: Player, scene: Node) -> void:
	var compass := (scene.get("hud") as Hud).compass
	await wait(0.3)
	check(compass.visible and compass.named == "The Crossings", "TC1 TC3 north from the quay lie the Crossings (named: %s)" % compass.named)
	check(&"portals" in compass.shown and not &"cairnmoor" in compass.shown, "TC4 from the quay the portals are one icon")
	for n in get_tree().get_nodes_in_group(&"compass_markers"):
		check(UiIconSet.shared().has((n as CompassMarker).icon), "TC2 %s has a picture" % (n as CompassMarker).shown_name())
	var shops := get_tree().get_nodes_in_group(&"compass_markers").map(func(n: Node) -> StringName: return (n as CompassMarker).icon)
	check([&"market", &"recipes", &"workshop", &"vow_bench", &"weekly_board", &"class_stones", &"mirror", &"dummies", &"training_yard"].all(func(id: StringName) -> bool: return id in shops), "TC2 every shop and place is on it")
	var big := get_tree().get_nodes_in_group(&"area_names")
	check(big.size() == 5 and not (big[0] as Node3D).visible, "TC8 the big floating names are hidden")
	var home := p.global_position
	p.global_position = Vector3(0, 0.3, -14)
	await wait(0.3)
	check(&"cairnmoor" in compass.shown and not &"portals" in compass.shown, "TC4 close by, each portal has its own icon")
	await shot("hub_compass_portals")
	var old_yaw := p.camera_yaw
	for gate in get_tree().get_nodes_in_group(&"dungeon_gates"):
		var to: Vector3 = gate.global_position - p.global_position
		p.camera_yaw = atan2(-to.x, -to.z)
		await wait(.3)
		check(gate.dungeon_id in compass.shown, "TC4 separate route icon for %s" % gate.dungeon_id)
	p.camera_yaw = old_yaw
	p.targeting.current_target = find("TrainingDummy")[0] as EnemyBase
	await wait(0.2)
	var frame := (scene.get("hud") as Hud)._target_panel
	check(frame.visible and frame.position.y >= compass.position.y + compass.size.y, "TC6 the target frame sits below the compass")
	await shot("hub_compass_target")
	p.targeting.current_target = null
	Settings.data.show_compass = false
	await wait(0.2)
	check(not compass.visible and (big[0] as Node3D).visible, "TC7 TC8 switched off, the big names come back")
	Settings.data.show_compass = true
	p.global_position = home
	await wait(0.3)


func run() -> void:
	await wait(1.0)
	var p := player()
	var scene := get_tree().current_scene
	p.camera_pitch = -0.2
	p.zoom = 10.0
	check(scene.name == "Runewick", "H1 the game starts in Runewick")
	check(p.global_position.distance_to(scene.get("spawn_points")[0]) < 1.0, "H4 the player arrives on the quay spawn point")
	check(Game.enemy_health_scale() > 0.0 and get_tree().get_nodes_in_group(&"enemies").all(func(e: Node) -> bool: return e is TrainingDummy), "H3 the only attackable things in town are dummies")
	await shot("hub_arrival")
	p.camera_yaw = PI
	await wait(0.3)
	await shot("hub_harbour")
	p.camera_yaw = 0.0
	await check_compass(p, scene)

	var window := get_tree().get_first_node_in_group(&"hub_window") as HubWindow
	# Market: give some gold and a spare gear piece, buy dust and a recipe, sell the piece.
	Game.gold = 200
	Game.bag.add({"kind": "gear", "name": "Hawser Belt", "rarity": "Blue", "slot": "Waist", "item_level": 100, "rolls": {"Crit": 40.0}})
	Game.bag.add({"kind": "gear", "name": "Barrow King's Hauberk", "rarity": "Purple", "slot": "Chest", "item_level": 100, "rolls": {"Haste": 40.0}})
	Game.bag.add({"kind": "gear", "name": "Wreckwalker Boots", "rarity": "Green", "slot": "Feet", "item_level": 100, "rolls": {"Mastery": 40.0}})
	var stalls := find("VendorStall")
	check(stalls.size() == 2, "H11 H12 two vendors on Market Row")
	var mats: VendorStall = stalls[0] if stalls[0].vendor_id == "materials" else stalls[1]
	var recipes: VendorStall = stalls[1] if mats == stalls[0] else stalls[0]
	await go_to(mats, 4.0)
	await shot("hub_market")
	var windows_before := GameWindow.open_count
	mats.interact(p)
	check(window.visible, "H10 E at a stall opens the trade window")
	check(mats.trader.player.current_animation == "stand/talk" or recipes.trader.player.current_animation == "stand/talk", "H23 the trader nods when you talk to them")
	for stall: VendorStall in stalls:
		check(stall.trader.player.has_animation(&"stand/idle"), "H22 the %s seller is a living person" % stall.vendor_id)
		_check_person(stall.trader, stall.vendor_id)
	mats.call(&"_buy", mats.data.vendors["materials"]["items"][0])
	check(Game.bag.count_of("Rune Dust") == 5 and Game.gold == 175, "H10 bought 5 Rune Dust for 25 gold")
	await wait(0.2)
	await shot("hub_vendor_window")
	mats.call(&"_sell", 0, false)
	check(Game.gold == 187 and Game.bag.count_of("Hawser Belt") == 0, "H9 sold a Blue belt for 12 gold")
	window.close_window()
	check(p.action_camera and GameWindow.open_count == windows_before, "AX2 trading preserves action steering and releases its cursor hold")
	await go_to(recipes, 4.0)
	recipes.interact(p)
	recipes.call(&"_buy", recipes.data.vendors["recipes"]["items"][0])
	check(Game.bag.count_of("Recipe: Enchant Chest: Tidebound") == 1 and Game.gold == 137, "H12 bought the Tidebound chest recipe for 50 gold")
	window.close_window()

	# Workshop: learn, enchant the chest, salvage the boots.
	var bench := find("WorkshopBench")[0] as WorkshopBench
	_check_person(bench.smith, "workshop")
	await go_to(bench, 4.0)
	bench.interact(p)
	var ri := -1
	for i in Game.bag.items.size():
		if Game.bag.items[i].get("kind") == "recipe":
			ri = i
	bench.call(&"_learn", ri)
	check("Enchant Chest: Tidebound" in Game.won_recipes, "H14 learned the recipe at the workshop")
	var chest := -1
	for i in Game.bag.items.size():
		if Game.bag.items[i].get("slot") == "Chest":
			chest = i
	bench.call(&"_pick", chest)
	bench.call(&"_enchant", "Enchant Chest: Tidebound", false)
	var enchanted := false
	for it in Game.bag.items:
		if it.get("slot") == "Chest" and it.get("enchant") == "Enchant Chest: Tidebound":
			enchanted = true
	check(enchanted and Game.bag.count_of("Rune Dust") == 0, "H15 enchanted the chest for 5 Rune Dust")
	var boots := -1
	for i in Game.bag.items.size():
		if Game.bag.items[i].get("slot") == "Feet":
			boots = i
	bench.call(&"_salvage", boots, false)
	check(Game.bag.count_of("Wreckwalker Boots") == 0 and Game.bag.count_of("Rune Dust") >= 3, "H13 salvaged Green boots into 3-5 Rune Dust")
	await wait(0.2)
	await shot("hub_workshop_window")
	window.close_window()
	await shot("hub_workshop")

	# Weekly board.
	var board := find("HubWeeklyBoard")[0] as HubWeeklyBoard
	await go_to(board, 4.0, Vector3(sin(deg_to_rad(20)), 0, cos(deg_to_rad(20))))
	board.interact(p)
	check(window.visible, "H21 the Weekly Board opens its window")
	check(_text_in(window).contains(str(Game.weekly.goals()[0]["title"])), "H21 the board lists this week's goals")
	await wait(0.2)
	check(_text_in(window).contains("Nothing in it yet"), "H21 with no cache to open, the board says how to get one")
	await shot("hub_weekly_window")
	window.close_window()
	check(_text_in_prompt("Ogham Seer"), "CH9 class stone prompts read as English (an Ogham Seer)")
	await _check_bag()
	await _check_typing()

	# Dummy Yard: a short trial.
	var sign := find("MeterBoardSign")[0] as MeterBoardSign
	sign.board.trial_seconds = 8.0
	sign.interact(p)
	check(sign.board.trial_armed, "H20 E at the meter board arms a trial")
	var dummies := get_tree().get_nodes_in_group(&"enemies")
	var target: EnemyBase = null
	for d in dummies:
		if (d as TrainingDummy).display_name == "Pack Dummy":
			target = d
			break
	p.global_position = target.global_position + Vector3(0, 0.3, 9)
	var t := 0.0
	while t < 10.0:
		ClassBot.step(p, target)
		await wait(0.1)
		t += 0.1
	check(not Game.best_trials.is_empty() and float(Game.best_trials.values()[0]) > 0.0, "H20 the trial finished and saved a best DPS")
	check(sign.board.in_fight() or not sign.board.recent.is_empty(), "H18 the board tracked the fight")
	p.global_position = sign.global_position + Vector3(0, 0.3, 14)
	var to := sign.global_position - p.global_position
	p.camera_yaw = atan2(-to.x, -to.z)
	await wait(0.4)
	await shot("hub_dummy_yard")

	# The Crossings: one entrance for each dungeon (H26), and a portal with no scene stays closed (H6).
	var road = preload("res://scripts/scenery/hawmoor_roads.gd").ROUTE
	var space := p.get_world_3d().direct_space_state
	for i in range(1, road.size()):
		var a: Vector3 = road[i-1]
		var b: Vector3 = road[i]
		if i == road.size()-1:
			b.z += 3.6
		var clear := true
		for offset in [-.55,0,.55]:
			var eye := Vector3.UP + (b-a).normalized().cross(Vector3.UP)*float(offset)
			clear = clear and space.intersect_ray(PhysicsRayQueryParameters3D.create(a+eye,b+eye,EnemyBase.LAYER_WORLD)).is_empty()
		for j in 11:
			var at := a.lerp(b,j*.1)
			clear = clear and not space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.35,at-Vector3.UP*.25,EnemyBase.LAYER_WORLD)).is_empty()
		check(clear, "H32 clear pass and ground on section %d" % i)
	var bell: DungeonGate = null
	var ferry: DungeonGate = null
	for n in find("DungeonGate"):
		if (n as DungeonGate).dungeon_id == &"wispmire":
			ferry = n
		else:
			bell = n
	check(find("DungeonGate").size() == 2 and bell != null and ferry != null, "H26 one entrance for the Salt Court and one for Wispmire")
	check(bell.destination == &"salt_court" and bell.title == Portal.CITY, "H30 the bell leads to the drowned city")
	check(ferry.is_open() and ferry.current_prompt(p).contains("Wispmire Hollow"), "E15 Wispmire Hollow's entrance is open")
	var stone := find("MarkStone")[0] as MarkStone
	var old := stone.portal
	Game.unlocked_marks[&"saltgrave"] = 10
	Game.pick_difficulty(0)
	stone.refresh()
	check(old.destination == &"saltgrave" and old.title == Portal.OLD_BARROW + " (Normal)", "H27 the old barrow starts at Normal")
	for i in 10:
		stone.interact(p)
	check(Game.picked_mark == 10 and old.title.contains("Mark 10"), "H27 the old barrow's portal names the chosen Mark")
	check(bell.look == 0 and ferry.look == 0, "H28 bell and ferry stay calm while their dungeons have no Marks")
	stone.interact(p)
	check(Game.shown_mark() == 0 and old.title.contains("Normal"), "H27 after the highest Mark the stone goes back to Normal")
	check(Game.portal_mark() == 10, "H27 the last Mark is remembered while Normal is picked")
	check(Game.normal_picked and get_tree().current_scene == scene, "H27 picking a difficulty never starts a run")
	# The looks are ready for when the city has Marks.
	bell.has_marks = true
	var seen: Array[int] = []
	for mark in range(1, 11):
		bell.show_mark(mark)
		if not bell.look in seen:
			seen.append(bell.look)
	check(seen == ([1, 2, 3] as Array[int]), "H28 the bell looks harder in three steps up to Mark 10")
	await go_to(bell, 9.0)
	await shot("hub_bell_mark_10")
	bell.show_mark(0)
	bell.has_marks = false
	bell.set_title(Portal.CITY)
	# Nobody falls down the steps or into the pond.
	for g: DungeonGate in [bell, ferry]:
		await go_to(g, 10.5 if g == ferry else 7.0, g.global_basis.z)
		Input.action_press(&"move_forward")
		await wait(2.5)
		Input.action_release(&"move_forward")
		check(p.global_position.y > -0.3 and g.to_local(p.global_position).z > -1.0, "H26 the way into %s stops you at the edge" % g.place)
		check(g.flat_distance(p.global_position) <= g.use_radius, "H5 you can use %s from where you stop" % g.place)
	check(ferry.global_position.z > 26 and ferry.global_basis.z.z < -.99, "H33 ferry faces the town from the south quay")
	for side in [-1.0, 1.0]:
		var start := ferry.to_global(Vector3(0, 1, 3.5))
		var stop := start + Vector3.RIGHT * 2.5 * float(side)
		check(not space.intersect_ray(PhysicsRayQueryParameters3D.create(start,stop,EnemyBase.LAYER_WORLD)).is_empty(), "H33 the jetty blocks a sideways fall")
	# A finished model takes the stand-in's place as soon as its file is there.
	var trial := Node3D.new()
	for part: String in ["move_boat", "light_prow"]:
		var n := Node3D.new()
		n.name = part
		trial.add_child(n)
		n.owner = trial
		n.position = Vector3(0, 2, -3)
	var packed := PackedScene.new()
	packed.pack(trial)
	trial.free()
	var home := GateArt.home
	GateArt.home = "user://trial_gate/"
	DirAccess.make_dir_recursive_absolute(GateArt.home)
	ResourceSaver.save(packed, GateArt.home + "gate_wispmire.tscn")
	var finished := DungeonGate.new()
	finished.dungeon_id = &"wispmire"
	finished.destination = &"wispmire"
	scene.add_child(finished)
	GateArt.home = home
	finished.global_position = Vector3(0, 0, 400)
	await wait(0.3)
	finished.show_mark(10)
	check(finished.art != null and finished.look == 3 and not finished.find_children("*", "OmniLight3D", true, false).is_empty(), "H31 a finished entrance replaces the stand-in, with its lights and looks")
	check(ferry.art == null or ResourceLoader.exists(GateArt.home + "gate_wispmire.glb"), "H31 the ferry in town is untouched")
	finished.queue_free()
	var closed := HubPortal.new()
	closed.title = "Nowhere"
	closed.needs_scene = "res://scenes/not_built_yet.tscn"
	check(not closed.is_open() and closed.current_prompt(p).contains("not open"), "H6 a portal whose scene isn't built says it isn't open yet")
	closed.free()
	p.global_position = Vector3(0, 0.3, -10)
	p.camera_yaw = 0.0
	p.camera_pitch = -0.15
	await wait(0.5)
	await shot("hub_portals")

	print("hub autotest: %d failed" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
