class_name MarshPictures
extends RefCounted
## Pictures of the rough Wispmire for the spec: --out=DIR, and --view=name for one of them.
## [where the camera is, what it looks at, how far you see, which lamps burn]. With a place in front both are
## seen from its middle, with @something from the first of those that hides, just as it jumps.

const VIEWS := {
	"at_ferry": ["landing", Vector3(6, 1.7, -7), Vector3(-3, 1.2, 9), 19.0, ["landing"]],
	"at_reeds": ["reeds", Vector3(8, 1.0, 11), Vector3(0, 1.3, 0), 19.0, []],
	"at_herons": ["herons", Vector3(-11, 1.2, 9), Vector3(1, 1.3, -1), 19.0, []],
	"at_ring": ["ring", Vector3(-19, 1.8, 17), Vector3(4, 2.0, -3), 30.0, []],
	"at_king": ["king", Vector3(-22, 1.8, -8), Vector3(14, 2.5, 2), 30.0, []],
	"at_offer": ["offer", Vector3(11, 1.5, 10), Vector3(0, 1.0, 0), 19.0, []],
	"at_names": ["names", Vector3(-12, 1.7, 13), Vector3(0, 1.5, 0), 19.0, []],
	"at_tower": ["tower", Vector3(13, 1.7, 15), Vector3(0, 7.0, 0), 19.0, []],
	"at_fairy": ["fairy", Vector3(13, 1.7, 13), Vector3(0, 2.5, 0), 24.0, []],
	"at_crannog": ["crannog", Vector3(-7, 1.7, 12), Vector3(4, 1.5, -5), 24.0, []],
	"at_hags": ["hags", Vector3(13, 1.1, 14), Vector3(0, 1.5, 0), 19.0, []],
	"at_lines": ["lines", Vector3(3, 1.7, 11), Vector3(-2, 1.7, 0), 19.0, []],
	"at_ford": ["ford", Vector3(-17, 1.1, 16), Vector3(2, 1.5, 0), 30.0, []],
	"at_washing": ["ford", Vector3(-7, 1.2, 5), Vector3(0.5, 0.0, -1.5), 30.0, []],
	"at_gifts": ["offer", Vector3(3.5, 1.5, 6.5), Vector3(0, 0.6, 0), 19.0, []],
	"at_weir": ["weir", Vector3(-7, 1.1, 10), Vector3(1, 0.5, -1), 19.0, []],
	"at_gallop": ["gallop", Vector3(18, 1.1, 20), Vector3(0, 1.5, 0), 30.0, []],
	"at_elk": ["elk", Vector3(8, 1.6, 12), Vector3(0, 3.5, 0), 19.0, []],
	"at_door": ["south", Vector3(5, 1.2, 13), Vector3(0, 3.5, -15), 30.0, []],
	"at_way_in": [Vector3(0, -0.6, 52), Vector3(0, 0.5, 20), 60.0, []],
	"at_court": [Vector3(-16, -0.9, 16), Vector3(4, 2.0, -5), 90.0, []],
	"ferry": ["landing", Vector3(1.5, 1.7, 7), Vector3(13, 1.0, -12), 19.0, ["landing"]],
	"swamp": [Vector3(-212, 1.0, 186), Vector3(-196, 0.8, 200), 19.0, []],
	"roots": [Vector3(-203.5, 0.95, 70), Vector3(-199, 0.9, 79), 19.0, []],
	"light": [Vector3(-160, 1.0, 190), Vector3(-132, 2.0, 150), 30.0, ["fairy"]],
	"mudjaw": ["@mudjaw", Vector3(0.6, 0.85, -4.4), Vector3(0, 0.25, 0), 19.0, []],
	"blackpike": ["@blackpike", Vector3(1.6, 0.9, -3.0), Vector3(0, 0.7, 0), 19.0, []],
	"riser": ["@bog_riser", Vector3(0.5, 0.95, -2.5), Vector3(0, 1.1, 0), 19.0, []],
	"wanderers": ["#", Vector3(1.5, 1.05, 9.5), Vector3(0, 1.1, 0), 19.0, []],
	"shrouds": ["lines", Vector3(-11, 1.9, 8), Vector3(2, 1.6, 0), 19.0, ["lines"]],
	"king": ["king", Vector3(-20, 2.2, 14), Vector3(8, 2.0, -4), 30.0, ["king"]],
	"names": ["names", Vector3(13, 2.0, 11), Vector3(0, 1.8, 0), 19.0, ["names"]],
	"elk": ["elk", Vector3(-11, 1.6, 9), Vector3(0, 4.0, 0), 24.0, ["elk"]],
	"mare": ["gallop", Vector3(-11, 1.6, 17), Vector3(0, 2.0, 0), 30.0, ["gallop"]],
	"crannog": ["crannog", Vector3(18, 1.6, 12), Vector3(0, 2.0, 0), 28.0, ["crannog"]],
	"tower": ["tower", Vector3(1.5, 17.6, -10.5), Vector3(40, 9.0, -60), 420.0, ["tower", "gallop", "names", "crannog", "elk", "west", "south", "fairy"]],
	"hill": [Vector3(9, 0.9, 92), Vector3(0, 8.0, 0), 110.0, ["south"]],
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
		var beast: Ambusher = null
		if v[0] is Vector3:
			cam.position = v[0]
			cam.look_at(v[1])
		else:
			var at := Vector3.ZERO
			if String(v[0]).begins_with("@"):
				for k in m.lurkers.size():
					if "@" + String(m.lurkers[k][0]) == v[0]:
						beast = m.hidden[k].members()[0]
						break
				at = beast.global_position
				beast.rotation.y = 0.0
				beast._show(true)
				if beast.model is SwampBeastModel:
					beast.model.position.y = 0.55 if v[0] == "@blackpike" else 0.04
			elif v[0] == "#":
				at = (m.packs.filter(func(p: Pack) -> bool: return p.pack_name == "Wanderers" and p.core.size() == 3)[0] as Pack).global_position
			else:
				at = m.spot(v[0])
				at.y = maxf(at.y, Marsh.WATER)
			cam.position = at + v[1]
			cam.look_at(at + v[2])
			v = v.slice(1)
		for id: String in v[3]:
			m.lamps[id].burn()
		air.fog_enabled = true
		air.fog_mode = Environment.FOG_MODE_DEPTH
		air.fog_depth_begin = float(v[2]) * 0.35
		air.fog_depth_end = float(v[2]) + 3.0
		air.fog_depth_curve = 1.0
		air.fog_density = 1.0
		for i in 4:
			if beast != null and beast.model is SwampBeastModel:
				(beast.model as SwampBeastModel).gape(1.0)
				(beast.model as SwampBeastModel)._open = 1.0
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
