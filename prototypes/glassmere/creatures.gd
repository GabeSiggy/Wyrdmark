extends Node3D
## Everything that lives in Glassmere, side by side, to look at up close.
##   godot --path . res://prototypes/glassmere/creatures.tscn -- --autotest=glassmere
## --out=DIR saves pictures: each of them standing, moving, and in a close-up.

const FOES: Array[StringName] = [&"briar_hound", &"stilled", &"kite_crow", &"cinder_folk", &"picker", &"reflection"]
const ANIMALS: Array[StringName] = [&"stag", &"deer", &"fawn", &"fox", &"hare", &"bird", &"owl", &"bat", &"fish"]
var _time := 0.0
var _beasts: Array[Dictionary] = []


func _ready() -> void:
	var world := Scenery.stage(self, Scenery.mood("runewick"))
	world.environment.volumetric_fog_enabled = false
	Scenery.block(self, Vector3(60, 1, 40), Vector3(0, -0.5, 0))
	var s := Sculpt.new(2)
	s.ground(Rect2(-30, -20, 60, 40), 2.0, func(_x: float, _z: float) -> float: return 0.0, func(_x: float, _z: float) -> Color: return Color("54402c"))
	s.commit(self)
	for i in FOES.size():
		for k in 2:
			var body := ForestModel.new()
			body.build(load("res://data/enemies/%s.tres" % FOES[i]) as EnemyData)
			add_child(body)
			body.position = Vector3(i * 2.6 - 6.5, 0.0 if FOES[i] != &"kite_crow" else k * 1.6, k * -3.5)
			body.rotation.y = PI + 0.5
			body.wings = float(k)
			if k == 1:
				body.windup_special(0.5)
			body.asleep = k == 1
	for i in ANIMALS.size():
		for k in 2:
			var body := Node3D.new()
			add_child(body)
			body.position = Vector3(i * 1.7 - 6.5, 0.0 if i < 6 else 0.8, 9.0 - k * 2.4)
			body.rotation.y = PI * 0.5 if k == 0 else 0.6
			var joints := ForestBodies.hang(body, ANIMALS[i], _joint)
			_beasts.append({"joints": joints, "run": k == 1})
	var camera := Camera3D.new()
	camera.fov = 50.0
	add_child(camera)
	camera.position = Vector3(0, 2.6, 17)
	camera.look_at(Vector3(0, 1.0, 0))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			await _pictures(a.get_slice("=", 1), camera)


func _joint(_id: StringName, parent: Node3D, at: Vector3, turn: Vector3) -> Node3D:
	var j := Node3D.new()
	parent.add_child(j)
	j.position = at
	j.rotation_degrees = turn
	return j


func _process(delta: float) -> void:
	_time += delta
	for b in _beasts:
		ForestBodies.stride(b.joints, _time * 2.0, 1.0 if b.run else 0.0, true)
		ForestBodies.flap(b.joints, _time * 3.0, 1.0 if b.run else 0.0)


func _pictures(out: String, camera: Camera3D) -> void:
	for shot: Array in [["foes-left", Vector3(-4, 1.7, 5.4), Vector3(-4, 1.0, 0)], ["foes-right", Vector3(4, 2.2, 6.4), Vector3(4, 1.7, 0)], ["animals-left", Vector3(-3.6, 1.3, 13.4), Vector3(-3.6, 0.7, 8.5)], ["animals-right", Vector3(4.4, 1.3, 11.6), Vector3(4.4, 0.7, 8)]]:
		camera.position = shot[1]
		camera.look_at(shot[2])
		for i in 9:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(out.path_join(shot[0] + ".jpg"), 0.92)
	get_tree().quit()
