extends Node
## Checks the three Blender-made Saltgrave bosses (models spec V23 to V28). Run with:
##   godot --headless --path . res://scenes/saltgrave_barrow.tscn -- --autotest=bosses
## With a window it also saves pictures to user://screenshots/bosses/.

const MOST_TRIANGLES := 26000
const MOST_PIECES := 9
## Materials that glow or stay smooth on purpose.
const PLAIN: Array[String] = ["Detail", "Eyes", "Hot", "Maw", "Blade"]
## For each boss: its wind-up tells, how long the cast is, the pose that lasts until the hit,
## and a bone with the least height it must reach (in metres).
const WIND_UPS: Dictionary[StringName, Array] = {
	&"brannoc": [[&"windup_harpoon", 3.0, &"harpoon_windup", "hand_r", 3.3], [&"windup_hullsmash", 1.8, &"smash_windup", "hand_l", 3.8]],
	&"morrigh": [[&"devour_inhale", 3.0, &"devour", "hand_r", 2.6]],
	&"hrafnkel": [[&"windup_blade", 1.6, &"blade_windup", "hand_r", 3.2], [&"raise_tide", 2.5, &"tide", "hand_l", 3.7]],
}
const OTHER_TELLS: Dictionary[StringName, Array] = {
	&"brannoc": [&"throw_harpoons", &"slam", &"toss_wreck", &"undertow_sweep", &"melee_swing"],
	&"morrigh": [&"devour_snap", &"spit_back", &"hex_flick", &"gorge"],
	&"hrafnkel": [&"sweep_blade", &"call_storm", &"point_judgment", &"melee_swing"],
}

var shots_dir := "user://screenshots/bosses"
var cam: Camera3D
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


func shot(id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots_dir, id])


## Height of a bone above the boss's feet, in metres.
func bone_height(m: RiggedBossModel, bone: String) -> float:
	var s := m.skeleton
	return (s.global_transform * s.get_bone_global_pose(s.find_bone(bone))).origin.y - (m.host as Node3D).global_position.y


func budget(id: StringName, m: RiggedBossModel) -> void:
	var triangles := 0
	var pieces := 0
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var mesh := (n as MeshInstance3D).mesh as ArrayMesh
		if mesh == null:
			continue
		pieces += 1
		for i: int in mesh.get_surface_count():
			triangles += mesh.surface_get_array_index_len(i) / 3
	check(triangles > 5000 and triangles <= MOST_TRIANGLES, "V26 %s has %d triangles, at most %d" % [id, triangles, MOST_TRIANGLES])
	check(pieces <= MOST_PIECES, "V26 %s has %d pieces, at most %d" % [id, pieces, MOST_PIECES])

	for name: String in m.mats:
		if name not in PLAIN:
			var look := m.mats[name]
			check(look.albedo_texture != null and look.normal_texture != null, "V27 %s's %s has a surface" % [id, name])
	var pictures := DirAccess.get_files_at(Surfaces.FOLDER)
	check(Array(pictures).filter(func(f: String) -> bool: return f.ends_with(".import")).size() <= 24, "V28 at most 12 surfaces are shared")


func aim_camera(b: BossBase, side: float) -> void:
	if cam == null:
		return
	cam.global_position = b.global_position + b.forward() * 7.5 + b.forward().cross(Vector3.UP) * side + Vector3(0, 2.6, 0)
	cam.look_at(b.global_position + Vector3(0, 2.2, 0))


func test_boss(id: StringName, b: BossBase) -> void:
	var p := get_tree().get_first_node_in_group(&"player") as Player
	p.global_position = b.arena_center + Vector3(5.0, 0.3, 8.0)
	# The boss stops thinking, only the model runs, so its own attacks don't get in the way.
	b.process_mode = Node.PROCESS_MODE_DISABLED
	b.model.process_mode = Node.PROCESS_MODE_ALWAYS
	b.global_position = Vector3(b.arena_center.x, b.global_position.y, b.arena_center.z)
	b.face_toward(b.global_position + Vector3(0, 0, 10))
	aim_camera(b, 2.5)
	var m := b.model as RiggedBossModel
	check(m != null, "V23 %s uses a Blender model" % id)
	budget(id, m)
	await wait(0.6)
	check(m.player.current_animation == &"idle", "V23 %s stands idle" % id)
	check(m.top > b.body_height * 0.95 and b._name_label.position.y > m.top, "V23 %s's name is above the head" % id)
	await shot("%s_1_idle" % id)

	b.velocity = b.forward() * 3.0
	await wait(0.6)
	check(m.player.current_animation == m._move_clip, "V23 %s moves its body while walking" % id)
	await shot("%s_2_walk" % id)
	b.velocity = Vector3.ZERO
	await wait(0.4)

	for tell: Array in WIND_UPS[id]:
		var seconds: float = tell[1]
		m.play_tell(tell[0], {"seconds": seconds, "target": p, "radius": 16.0})
		await wait(seconds * 0.8)
		var high := bone_height(m, tell[3])
		check(high >= float(tell[4]), "V24 %s: %s is up after 80%% of the cast (%.1f m)" % [id, tell[0], high])
		m.melee_swing()
		await wait(seconds * 0.12)
		check(m.current_pose == tell[2], "V24 %s: an auto attack doesn't cut %s short" % [id, tell[0]])
		await shot("%s_3_%s" % [id, tell[0]])
		m.cancel_tells()
		await wait(0.5)
		check(m.player.current_animation == &"idle", "V24 %s goes back to idle after a cancelled %s" % [id, tell[0]])
	for tell: StringName in OTHER_TELLS[id]:
		m.play_tell(tell, {"seconds": 1.5, "at": p.global_position, "targets": [p.global_position]})
		var length := m.player.current_animation_length
		check(m.current_pose != &"rest", "V24 %s: %s moves the body" % [id, tell])
		await wait(0.35)
		await shot("%s_4_%s" % [id, tell])
		await wait(length - 0.1)
		check(m.current_pose == &"rest", "V24 %s settles again after %s" % [id, tell])

	var standing := bone_height(m, "head")
	b.process_mode = Node.PROCESS_MODE_INHERIT
	b._die()
	await wait(0.9)
	await shot("%s_5_dying" % id)
	await wait(m.player.get_animation(&"death").length - 0.5)
	check(b.visible and bone_height(m, "head") < standing * 0.72, "V25 %s has fallen and still lies there (head %.1f m, was %.1f m)" % [id, bone_height(m, "head"), standing])
	await shot("%s_6_dead" % id)
	await wait(RiggedBossModel.LIE_STILL)
	check(not b.visible, "V25 %s is gone after that" % id)


func run() -> void:
	await wait(0.5)
	if DisplayServer.get_name() != "headless":
		cam = Camera3D.new()
		cam.fov = 45.0
		get_tree().current_scene.add_child(cam)
		cam.make_current()
		for n in get_tree().current_scene.get_children():
			if n is Hud:
				(n as Hud).visible = false
	var kinds: Dictionary[StringName, Script] = {&"brannoc": Brannoc, &"morrigh": Morrigh, &"hrafnkel": Hrafnkel}
	for id: StringName in kinds:
		for e in get_tree().get_nodes_in_group(&"enemies"):
			if e.get_script() == kinds[id]:
				await test_boss(id, e as BossBase)
	print("\nbosses autotest: %d problem(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)
