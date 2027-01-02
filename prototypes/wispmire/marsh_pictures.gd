class_name MarshPictures
extends RefCounted
## Pictures of the rough Wispmire for the spec: --out=DIR, and --view=name for one of them.
## [where the camera is, what it looks at, how far you see, which lamps burn]

const VIEWS := {
	"ferry": [Vector3(-27, 2.0, 236), Vector3(-34, 2.0, 200), 30.0, ["landing"]],
	"lights": [Vector3(-30, 2.2, 190), Vector3(-24, 5.0, 150), 27.0, ["landing", "cross", "fairy", "ring", "hags", "fold"]],
	"togher": ["reeds", "ring", 1.9, 27.0, ["ring", "reeds"]],
	"shrouds": [Vector3(60, 2.3, 168), Vector3(74, 2.0, 158), 30.0, ["lines"]],
	"cut": ["deep", "king", 2.0, 30.0, ["deep"]],
	"wood": [Vector3(-94, -4.0, -29), Vector3(-107, -2.5, -40), 40.0, ["oaks"]],
	"names": [Vector3(-42, 3.2, -105), Vector3(-56, 2.5, -118), 30.0, ["names"]],
	"elk": [Vector3(85, 2.2, -28), Vector3(97, 5.0, -38), 32.0, ["elk"]],
	"mare": [Vector3(149, 2.0, -60), Vector3(152, 2.2, -69), 32.0, ["gallop"]],
	"crannog": [Vector3(178, 2.6, 24), Vector3(163, 2.5, 12), 34.0, ["crannog"]],
	"tower": [Vector3(12, 19.0, -112), Vector3(14, 0.0, 40), 420.0, ["tower", "ring", "gallop", "names", "north", "east", "far", "elk", "hoof", "fairy", "crannog", "fold", "long", "offer"]],
	"sunk": [Vector3(6, 3.0, 76), Vector3(0, 2.0, 0), 75.0, ["south", "north", "east"]],
	"hill": [Vector3(24, 7.0, 84), Vector3(0, 8.0, 0), 190.0, ["south", "north", "ring", "gallop", "ford"]],
	"court": [Vector3(0, 0.4, 22), Vector3(0, 2.5, -8), 90.0, ["south"]],
}

var m: Marsh
var air: Environment


func _init(marsh: Marsh, world: WorldEnvironment) -> void:
	m = marsh
	air = world.environment


func run(out: String) -> void:
	var cam := Camera3D.new()
	cam.fov = 74.0
	cam.far = 1600.0
	m.add_child(cam)
	cam.make_current()
	for shot: String in VIEWS:
		if m._arg("view") != "" and not shot in m._arg("view").split(","):
			continue
		var v: Array = VIEWS[shot]
		if v[0] is Vector3:
			cam.position = v[0]
			cam.look_at(v[1])
		else:
			for w: Dictionary in m.ways:
				if w.from == v[0] and w.to == v[1]:
					var p: Array = w.points[int(w.points.size() * 0.45)]
					var q: Array = w.points[int(w.points.size() * 0.45) + 4]
					cam.position = Vector3(p[0], m.ground_at(p[0], p[1]) + v[2], p[1])
					cam.look_at(Vector3(q[0], m.ground_at(q[0], q[1]) + v[2], q[1]))
			v = [0, 0, v[3], v[4]]
		for id: String in v[3]:
			m.lamps[id].burn()
		if shot in ["hill", "court"]:
			m.hill.open_now()
		else:
			m.hill.risen = false
			if m.hill._move != null:
				m.hill._move.kill()
			m.hill.inside.hide()
			m.hill.position.y = HollowHill.SUNK
			m.hill.water.position.y = Marsh.WATER
			m.hill.water.show()
		air.fog_enabled = true
		air.fog_mode = Environment.FOG_MODE_DEPTH
		air.fog_depth_begin = float(v[2]) * 0.35
		air.fog_depth_end = float(v[2]) + 3.0
		air.fog_depth_curve = 1.0
		air.fog_density = 1.0
		for i in 4:
			await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_jpg(out.path_join(shot + ".jpg"), 0.9)
		print("saved ", shot)
		for l: MarshLamp in m.lamps.values():
			if l.burning:
				_dark(l)
	m.get_tree().quit()


func _dark(l: MarshLamp) -> void:
	l.burning = false
	for c in l.get_children():
		if c is OmniLight3D or c is ClearPatch or (c is MeshInstance3D and (c as MeshInstance3D).mesh is QuadMesh):
			c.queue_free()
