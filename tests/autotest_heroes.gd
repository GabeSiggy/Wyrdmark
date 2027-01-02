extends Node
## Checks how the player's Blender-made model moves (models spec V18 to V22, V27, V29 to V32; weapons spec W1 to W7). Run with:
##   godot --headless --path . res://scenes/training_yard.tscn -- --autotest=heroes --class=ogham_seer --fixed-fps 60
## With a window it also saves pictures to user://screenshots/heroes/.

var shots_dir := "user://screenshots/heroes"
var cam: Camera3D
## Where the camera sits, seen from the player: right, up, behind.
var view := Vector3(1.6, 1.5, 3.2)
var _failures: int = 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	Game.debug_god_mode = true
	run.call_deferred()


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _process(_delta: float) -> void:
	var p := player()
	if cam != null and p != null:
		cam.global_position = p.global_position + p.global_basis * view
		cam.look_at(p.global_position + Vector3(0, 1.0, 0))


func shot(id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [shots_dir, Game.player_class, id])


## Height of a bone above the player's feet, in metres.
func bone_height(p: Player, bone: String) -> float:
	var s := p.model.skeleton
	return (s.global_transform * s.get_bone_global_pose(s.find_bone(bone))).origin.y - p.global_position.y


func amount(p: Player, id: String) -> float:
	return p.model.tree.get("parameters/%s/blend_amount" % id)


## V18: every look in the wardrobe and every creation choice has its parts, within the budget.
func wardrobe() -> void:
	var all: Array[String] = []
	var triangles := {}
	var scene := (load(ClassData.of(Game.player_class).model) as PackedScene).instantiate()
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		all.append(String(n.name))
		var mesh := (n as MeshInstance3D).mesh as ArrayMesh
		var count := 0
		for i: int in mesh.get_surface_count():
			count += mesh.surface_get_array_index_len(i) / 3
		triangles[String(n.name)] = count
	scene.free()
	var missing: Array[String] = []
	var c: StringName = Game.player_class
	var slots := {}
	for slot: String in ["head", "outfit", "weapon"]:
		slots[slot] = [&"class"]
		for item: CosmeticItem in Cosmetics.catalog.looks_for(StringName(slot), c):
			slots[slot].append(item.model_key if item.model_key != &"" else &"class")
			if slot=="weapon" and ClassModel.RelicKit.LOOKS.has(item.model_key):
				# Relics are forged at equip time instead of baked into the class GLB.
				var id: int = ClassModel.RelicKit.LOOKS[item.model_key]
				var key := "weapon_"+String(item.model_key)
				var total := 0
				for hand in (2 if c==&"wreck_captain" else 1):
					var relic := ClassModel.RelicKit.new().forge(id,hand==1)
					var count := 0
					for surface in relic.get_surface_count():
						count += maxi(relic.surface_get_array_index_len(surface),relic.surface_get_array_len(surface))/3
					check(count>0 and ClassModel.RelicKit.fits(id,c),"V18 generated "+key)
					total += count
				if total>0:
					all.append(key)
					triangles[key] = total
	var most := 0
	for outfit: StringName in slots["outfit"]:
		for head: StringName in slots["head"]:
			for weapon: StringName in slots["weapon"]:
				for hair in 6:
					for beard in 4:
						var look := {"outfit": outfit, "head": head, "weapon": weapon, "hair_style": hair, "beard": beard, "markings": 1 + hair % 4}
						var sum := 0
						for part: String in ClassModel.parts_for(c, look):
							if part in all:
								sum += triangles[part]
							elif part not in ClassModel.NOTHING_TO_SHOW and part not in missing:
								missing.append(part)
						most = maxi(most, sum)
	check(missing.is_empty(), "V18 every look has its model parts %s" % [missing])
	check(most <= 350000, "V45 the heaviest look has %d triangles, at most 350000" % most)
	var hair_bones := ["lock_1", "lock_2"].filter(func(b: String) -> bool: return player().model.skeleton.find_bone(b) >= 0)
	check(hair_bones.size() == 2, "V22 long hair has bones to sway on")
	var main := player().model.body_material
	check(main.albedo_texture != null and main.normal_texture != null, "V27 the outfit has a surface")


## The weapon's runes, trail, moving parts and hits (weapons spec).
func weapon(p: Player) -> void:
	var w := p.model.weapon
	p.model.host = null
	var three: Array[Color] = [Color.RED, Color.GREEN, Color.BLUE]
	w.set_runes(three)
	await wait(0.7)
	check(w._slates.all(func(s: StandardMaterial3D) -> bool: return s != null and s.emission_energy_multiplier > 1.0), "W2 three carved runes light up on the weapon")
	await shot("7_runes")
	var none: Array[Color] = []
	w.set_runes(none)
	await wait(0.7)
	check(w._slates.all(func(s: StandardMaterial3D) -> bool: return is_zero_approx(s.emission_energy_multiplier)), "W2 spending them puts them out")
	check(w._slices.is_empty(), "W3 no trail while standing still")
	var bolt := AbilityData.new()
	bolt.targeting = AbilityData.Targeting.TARGETED
	var seen := {}
	for i in 6:
		seen[p.model.action_for(bolt)] = true
	check(seen.size() >= 2, "W7 attacks take turns: %s" % [seen.keys()])
	var shown := w.hits_shown
	w.hit(p.global_position + Vector3.UP, true)
	await wait(0.2)
	check(w.hits_shown == shown, "W4 damage without a swing shows no weapon hit")
	p.model.use_ability(bolt)
	w.hit(p.global_position + Vector3.UP, true)
	check(w.hits_shown == shown, "W4 the hit waits for the blade")
	var longest := 0
	for i in 30:
		await get_tree().process_frame
		longest = maxi(longest, w._slices.size())
	check(w.hits_shown == shown + 1, "W4 and then shows once")
	check(longest >= 3, "W3 the swing leaves a trail (%d steps)" % longest)
	await wait(0.8)
	p.model.host = p


func run() -> void:
	await wait(0.5)
	var p := player()
	var m := p.model
	if DisplayServer.get_name() != "headless":
		cam = Camera3D.new()
		cam.fov = 50.0
		get_tree().current_scene.add_child(cam)
		cam.make_current()
		for n in get_tree().current_scene.get_children():
			if n is Hud:
				(n as Hud).visible = false
	await wait(0.5)
	await shot("1_idle_back")
	view = Vector3(-0.9, 1.4, -3.2)
	await wait(0.1)
	await shot("2_idle_front")

	wardrobe()

	# V19: the legs follow the way you move.
	view = Vector3(2.6, 1.3, 2.4)
	for way: Array in [["move_forward", Vector2(0, 1)], ["move_right", Vector2(1, 0)], ["move_left", Vector2(-1, 0)], ["move_back", Vector2(0, -1)]]:
		Input.action_press(way[0])
		await wait(0.5)
		var at: Vector2 = m.tree.get("parameters/run/blend_position")
		check(at.dot(way[1]) > 0.9, "V19 %s plays the matching run (%.1f, %.1f)" % [way[0], at.x, at.y])
		await shot("3_%s" % way[0])
		Input.action_release(way[0])
		await wait(0.1)
	# V19: running lifts the feet, one after the other.
	Input.action_press(&"move_forward")
	await wait(0.3)
	var top := 0.0
	for i in 30:
		await get_tree().process_frame
		top = maxf(top, bone_height(p, "foot_r"))
	if m.can_overload():
		check(bone_height(p, "foot_l") > 0.15, "V30 the Stormcaller floats, even on the run (%.2f m)" % bone_height(p, "foot_l"))
	else:
		check(top > 0.2, "V19 a running foot leaves the ground (%.2f m)" % top)
	# Striking on the run: the legs carry on.
	m.play_action(m.action_for(load("res://data/abilities/stormcaller/lightning_bolt.tres") as AbilityData))
	await wait(0.15)
	check(m.tree.get("parameters/act/active"), "V20 an action plays on the run")
	await shot("4_strike_running")
	Input.action_press(&"jump")
	await wait(0.1)
	Input.action_release(&"jump")
	await wait(0.2)
	check(amount(p, "air") > 0.9, "V19 a jump shows the jump pose (%.2f)" % amount(p, "air"))
	await shot("5_jump")
	Input.action_release(&"move_forward")
	await wait(1.0)
	check(amount(p, "air") < 0.1, "V19 landing ends it")

	# V20: one motion per kind of ability.
	view = Vector3(-1.9, 1.4, -2.8)
	var a := AbilityData.new()
	for kind: Array in [["aimed", AbilityData.Targeting.TARGETED], ["ground", AbilityData.Targeting.GROUND], ["self", AbilityData.Targeting.SELF]]:
		a.targeting = kind[1]
		m.use_ability(a)
		await wait(0.17)
		check(m.tree.get("parameters/act/active"), "V20 %s abilities have a motion" % kind[0])
		await shot("6_%s" % kind[0])
		await wait(0.9)
		check(not m.tree.get("parameters/act/active"), "V20 and it ends by itself")
	# The model normally follows the player's own cast bar. Let go of it to hold a cast by hand.
	m.host = null
	m.begin_cast()
	await wait(0.6)
	check(amount(p, "cast") > 0.9, "V20 casting holds a pose")
	await shot("7_cast")
	m.end_cast()
	m.host = p
	await wait(0.4)

	await weapon(p)
	# V32: a full charge turns the Stormcaller into the ball, and letting go brings the hands back.
	var hand := m.skeleton.find_bone("fore_l")
	if m.can_overload():
		m.host = null
		m.set_charge(0.5)
		await wait(0.3)
		check(m._ball.amount < 0.01, "V32 half a charge makes no ball yet")
		m.set_charge(1.0)
		await wait(1.0)
		check(m._ball.amount > 0.99 and m._ball.visible, "V32 a ready Overload makes the ball")
		check(m.skeleton.get_bone_pose_scale(hand).x < 0.1, "V32 the arms dissolve into it")
		await shot("7_overload")
		m.set_charge(0.0)
		await shot("7_overload_released")
		await wait(1.2)
		check(not m._ball.visible and m.skeleton.get_bone_pose_scale(hand).x > 0.99, "V32 letting go brings the hands back")
		m.host = p
	# V19: resting kneels.
	var standing := bone_height(p, "hips")
	p.health = p.max_health * 0.2
	p.start_rest()
	await wait(0.8)
	check(bone_height(p, "hips") < standing - 0.25, "V19 resting goes down low")
	await shot("8_rest")
	p.stop_rest()
	await wait(0.6)

	# V21: falling over and getting up again.
	Game.debug_god_mode = false
	p.die("the test")
	await wait(1.1)
	check(bone_height(p, "chest") < 0.5, "V21 a dead hero lies on the ground (chest %.2f m up)" % bone_height(p, "chest"))
	check(is_zero_approx(p.rotation.z), "V21 the body falls, not the whole player and camera")
	await shot("9_dead")
	p.respawn()
	await wait(0.5)
	check(bone_height(p, "chest") > 0.9, "V21 and stands again after a respawn")
	print("\nheroes autotest: %d problem(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)
