class_name GlassmereWalkFilm
extends RefCounted
## Films a walk past every place of the rough Glassmere, and down to the queen.
##
##   ... glassmere.tscn -- --autotest=glassmere --film=DIR   (Godot: --fixed-fps 24)
##
## --plan only writes walk.json (where the camera is in every frame). --from= and --to= film a part,
## --every=48 takes only some frames, for a quick look.

const FPS := 24.0
const EYE := 1.9
## Every place once, each step along a way that exists.
const ROUTE: Array[String] = ["gate", "mile", "drift", "stones", "thorn", "hart", "ford", "fall", "roots", "nessa", "hut", "wall", "tree", "orchard", "hives", "burnt", "cider", "kiln", "ash", "under", "blind", "wash", "hush", "mill", "s7"]
const WALK := 12.5
const LINGER := 5.2
## What to look at in a place, in order, from its middle. Without an entry: the middle, at eye height.
const LOOK := {
	"gate": [Vector3(0, 7, 0), Vector3(40, 60, -60)],
	"stones": [Vector3(0, 3, 0), Vector3(60, 50, -60)],
	"hart": [Vector3(0, 3, 0)], "fall": [Vector3(0, 4, 0)], "ash": [Vector3(0, 1.2, 0)], "roots": [Vector3(0, 3.5, 0)],
	"nessa": [Vector3(0, 3, 0), Vector3(-5, 7, -5)],
	"hut": [Vector3(0, 2, -4)], "burnt": [Vector3(0, 2, -4)], "cider": [Vector3(2, 2, -1)], "mill": [Vector3(4, 2.6, -4)],
	"tree": [Vector3(0, 6, -10), Vector3(0, 26, -10)],
	"wall": [Vector3(0, 3.6, 0)], "orchard": [Vector3(0, 3, 0)], "kiln": [Vector3(0, 5, 0)],
	"under": [Vector3(0, 0.5, 0)], "hush": [Vector3(0, 1.4, 0), Vector3(4, 1.1, 10)],
	"s7": [Vector3(-7, 12, -80)],
}

var w: Node3D
var frames: Array[Dictionary] = []


func _init(forest: Node3D) -> void:
	w = forest


func _shot(pos: Callable, look: Callable, seconds: float, id: String) -> void:
	var count := int(seconds * FPS)
	for i in count:
		var t := float(i) / (count - 1)
		var k := t * t * (3.0 - 2.0 * t)
		frames.append({"at": pos.call(k), "look": look.call(k), "id": id, "cut": i == 0})


func plan() -> void:
	_shot(func(t: float) -> Vector3: return Vector3(-96, 60, 128).lerp(Vector3(-66, 64, 84), t),
		func(t: float) -> Vector3: return Vector3(0, 70, 0).lerp(Vector3(0, 84, 0), t), 7.0, "title")
	_walk(ROUTE.slice(0, ROUTE.find("tree") + 1))
	var trunk: Vector3 = w.spot("tree") + Vector3(0, 0, -10)
	_shot(func(t: float) -> Vector3: return trunk + Vector3(cos(1.2 + t * 2.6) * 14.5, 6.0 + t * 46.0, sin(1.2 + t * 2.6) * 14.5),
		func(t: float) -> Vector3: return (trunk + Vector3.UP * (7.0 + t * 42.0)).lerp(Vector3(0, 76, 0), smoothstep(0.45, 1.0, t)), 9.0, "tree_top")
	_walk(ROUTE.slice(ROUTE.find("tree"), ROUTE.find("burnt") + 1))
	var cellar := GlassmereDressing.CELLAR
	_shot(func(t: float) -> Vector3: return cellar + Vector3(7.5 - t * 12.0, 2.1, 9.0 - t * 2.5),
		func(t: float) -> Vector3: return cellar + Vector3(-t, 2.2, -4), 7.0, "widow")
	_walk(ROUTE.slice(ROUTE.find("burnt"), ROUTE.find("hush") + 1))
	var girl: Vector3 = w.spot("hush") + Vector3(4.0, 0, 9.5)
	_shot(func(t: float) -> Vector3: return girl + Vector3(-1.9 + t * 0.9, 1.5, -3.2 + t * 1.3), func(_t: float) -> Vector3: return girl + Vector3(0.1, 1.05, 0.8), 4.5, "daughter")
	_walk(ROUTE.slice(ROUTE.find("hush")))
	_shot(_down_the_jetty, func(t: float) -> Vector3: return Vector3(0, lerpf(2.0, 7.0, t), -12), 9.0, "mere")
	_shot(func(t: float) -> Vector3: return Vector3(sin(0.5 - t * 1.0) * 15.0, -7.2 + t * 1.0, -12 + cos(0.5 - t * 1.0) * 15.0),
		func(t: float) -> Vector3: return Vector3(-1.5, 6.0 + t * 2.0, -13), 6.0, "queen")
	_shot(func(t: float) -> Vector3: return Vector3(-7 + t * 2.0, -6.2 + t, 1.5 + t), func(_t: float) -> Vector3: return Vector3(-2.5, 8.5, -11), 4.0, "still")
	_shot(func(t: float) -> Vector3: return Vector3(20, -4, 30).lerp(Vector3(24, 40, 30), t),
		func(t: float) -> Vector3: return Vector3(0, 8, -12).lerp(Vector3(0, 78, 0), t), 9.0, "end")


func _down_the_jetty(t: float) -> Vector3:
	var p: Vector3 = w.spot("s7")
	var goal := Vector3(3, -9, 6)
	var at := p.lerp(goal, t)
	at.y = maxf(w.ground_at(at.x, at.z), w.ground_at(at.x * 1.04, at.z * 1.04)) + EYE + 0.2
	return at


func _way(a: String, b: String) -> Array[Vector3]:
	for way: Dictionary in w.ways:
		if (way.from == a and way.to == b) or (way.from == b and way.to == a):
			var found: Array[Vector3] = []
			for q: Array in way.points:
				found.append(Vector3(q[0], q[2], q[1]))
			if way.from == b:
				found.reverse()
			return found
	push_error("no way %s-%s" % [a, b])
	return []


func _walk(stops: Array[String]) -> void:
	# 1. The line: ways, and half a turn round the middle of every place.
	var line: Array[Vector3] = []
	var place_at: Array[Vector2] = []  # where on the line each place begins and ends, in points
	for i in stops.size():
		var id := stops[i]
		var mid: Vector3 = w.spot(id)
		var r: float = float(w.places[id].radius) * (0.58 if w.places[id].kind == "boss" else (0.27 if id == "hush" else 0.52))
		var before := _way(stops[i - 1], id) if i > 0 else ([] as Array[Vector3])
		var after := _way(id, stops[i + 1]) if i < stops.size() - 1 else ([] as Array[Vector3])
		var enter := _leave(before, mid, r, true)
		var exit := _leave(after, mid, r, false)
		if i == 0:
			enter = mid - (exit - mid)
		if i == stops.size() - 1:
			exit = mid - (enter - mid) * (0.5 if id == "s7" else 1.0)
		var a0 := atan2(enter.z - mid.z, enter.x - mid.x)
		var turn := angle_difference(a0, atan2(exit.z - mid.z, exit.x - mid.x))
		var best: Array[Vector3] = []
		var best_room := -1e9
		for sweep: float in [turn, turn - signf(turn) * TAU]:
			var arc: Array[Vector3] = []
			var room := -absf(sweep) * 1.2
			for k in 25:
				var a := a0 + sweep * k / 24.0
				var at := mid + Vector3(cos(a), 0, sin(a)) * r
				arc.append(at)
				for wall: Vector3 in w.solids:
					room -= maxf(0.0, wall.z + 1.0 - Vector2(at.x - wall.x, at.z - wall.y).length())
			if room > best_room:
				best_room = room
				best = arc
		var first := line.size()
		line.append_array(best)
		place_at.append(Vector2(first, line.size() - 1))
		for q in after:
			if Vector2(q.x - mid.x, q.z - mid.z).length() > r:
				var next: Vector3 = w.spot(stops[i + 1])
				var next_r := float(w.places[stops[i + 1]].radius) * 0.58
				if Vector2(q.x - next.x, q.z - next.z).length() > next_r:
					line.append(q)
	# 2. Even steps of 0.25 m, rounded off, kept out of walls.
	var steps: Array[Vector3] = []
	var marks: Array[Vector2] = []
	var index: Array[int] = []
	for i in line.size():
		index.append(steps.size())
		if i == line.size() - 1:
			steps.append(line[i])
			break
		var n := maxi(1, int(line[i].distance_to(line[i + 1]) / 0.25))
		for k in n:
			steps.append(line[i].lerp(line[i + 1], float(k) / n))
	for m in place_at:
		marks.append(Vector2(index[int(m.x)], index[int(m.y)]))
	steps = _smooth(steps, 9)
	for k in 3:
		for i in steps.size():
			for wall: Vector3 in w.solids:
				var off := Vector2(steps[i].x - wall.x, steps[i].z - wall.y)
				if off.length() < wall.z + 1.1:
					off = off.normalized() * (wall.z + 1.1)
					steps[i] = Vector3(wall.x + off.x, steps[i].y, wall.y + off.y)
		steps = _smooth(steps, 5)
	for i in steps.size():
		steps[i].y = w.ground_at(steps[i].x, steps[i].z) + EYE
	steps = _smooth(steps, 9)
	# 3. Walk it: quick on the ways, slow in the places.
	var along := 0.0
	var speed := 0.0
	var run: Array[Dictionary] = []
	var aims: Array[Vector3] = []
	while along < steps.size() - 2:
		var i := int(along)
		var here := steps[i].lerp(steps[i + 1], along - i)
		var close := 0.0
		var id := ""
		var aim := steps[mini(i + 36, steps.size() - 1)]
		if i + 36 >= steps.size():
			aim = here + (steps[-1] - steps[-12]).normalized() * 9.0
		var name_id := ""
		for m in marks.size():
			var lead: float = 30.0
			if i > marks[m].x - lead - 24 and i < marks[m].y + 8:
				name_id = stops[m]
			if i > marks[m].x - lead and i < marks[m].y - 4:
				var inside := smoothstep(marks[m].x - lead, marks[m].x + 6, i) * (1.0 - smoothstep(lerpf(marks[m].x, marks[m].y, 0.72), marks[m].y - 4, i))
				close = inside
				id = stops[m]
				var look: Array = LOOK.get(id, [Vector3(0, 1.4, 0)])
				var t := clampf((i - marks[m].x) / (marks[m].y - marks[m].x), 0.0, 1.0)
				var what: Vector3 = look[0]
				if look.size() > 1:
					what = what.lerp(look[1], smoothstep(0.4, 0.65, t))
				var goal: Vector3 = w.spot(id) + what
				# Aim by direction, so near and far targets blend evenly.
				aim = here + ((aim - here).normalized() * (1.0 - close) + (goal - here).normalized() * close).normalized() * 9.0
				break
		var wish := lerpf(WALK, LINGER, close)
		speed = move_toward(speed, wish, 7.0 / FPS)
		run.append({"at": here, "id": name_id, "cut": run.is_empty()})
		aims.append((aim - here).normalized())
		along += speed / FPS / 0.25
	aims = _smooth(aims, 13)
	for i in run.size():
		run[i].look = (run[i].at as Vector3) + aims[i].normalized() * 9.0
		frames.append(run[i])


## Where a way crosses the circle round a place.
func _leave(way: Array[Vector3], mid: Vector3, r: float, last: bool) -> Vector3:
	var found := mid + Vector3(r, 0, 0)
	for i in way.size():
		var q := way[way.size() - 1 - i] if last else way[i]
		if Vector2(q.x - mid.x, q.z - mid.z).length() > r:
			return q
	return found


func _smooth(list: Array[Vector3], reach: int) -> Array[Vector3]:
	for turn in 2:
		var sums: Array[Vector3] = [Vector3.ZERO]
		for v in list:
			sums.append(sums[-1] + v)
		var out: Array[Vector3] = []
		for i in list.size():
			var half := mini(reach, mini(i, list.size() - 1 - i))
			out.append((sums[i + half + 1] - sums[i - half]) / (half * 2 + 1))
		list = out
	return list


func run(out: String) -> void:
	plan()
	_mind_the_arch()
	_steady()
	var list: Array = []
	for f in frames:
		var at: Vector3 = f.at
		var look: Vector3 = f.look
		list.append([snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01), snappedf(atan2(look.x - at.x, look.z - at.z), 0.001), f.id, f.cut])
	FileAccess.open(out.path_join("walk.json"), FileAccess.WRITE).store_string(JSON.stringify(list))
	print("film: %d frames, %.0f s" % [frames.size(), frames.size() / FPS])
	if "--plan" in OS.get_cmdline_user_args():
		w.get_tree().quit()
		return
	var camera := Camera3D.new()
	camera.fov = 74.0
	camera.far = 1500.0
	w.add_child(camera)
	camera.make_current()
	var falling: Node3D = load("res://tools/creative/autumn.gd").new()
	falling.set("mode", 2)
	w.add_child(falling)
	# --scale=0.7 draws fewer pixels and sharpens them, for a computer without a graphics card.
	if w._arg("scale") != "":
		w.get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
		w.get_viewport().scaling_3d_scale = float(w._arg("scale"))
		for sun: DirectionalLight3D in w.find_children("*", "DirectionalLight3D", true, false):
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			sun.directional_shadow_max_distance = 80.0
	if "--plain" in OS.get_cmdline_user_args():
		var air: Environment = w.get_world_3d().environment
		if air == null:
			air = (w.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
		air.ssao_enabled = false
		air.ssil_enabled = false
		air.ssr_enabled = false
		air.sdfgi_enabled = false
	var from := int(w._arg("from")) if w._arg("from") != "" else 0
	var to := int(w._arg("to")) if w._arg("to") != "" else frames.size()
	var every := maxi(1, int(w._arg("every")))
	var drawn := 0
	var began := 0
	var leaves: MultiMesh = null
	var open_sky := 1.0
	# --spans=402-431,631-665 films only those frames again. --since= says where that film had begun,
	# so the leaves hang where they did.
	var todo: Array = range(from, mini(to, frames.size()), every)
	if w._arg("spans") != "":
		todo = []
		for span in w._arg("spans").split(","):
			todo.append_array(range(int(span.get_slice("-", 0)), int(span.get_slice("-", 1)) + 1))
	var before := -99
	for i: int in todo:
		var f := frames[i]
		var jump: bool = drawn == 0 or f.cut or i != before + every
		before = i
		if w._arg("since") != "":
			var cuts := 1
			for k in range(int(w._arg("since")) + 1, i + 1):
				cuts += 1 if frames[k].cut else 0
			falling.set("clock", (i - int(w._arg("since")) + cuts * 2 - (2 if jump else 0)) / FPS)
		camera.position = f.at
		camera.look_at(f.look)
		# She stops time: every leaf, spark and drop holds still, and the colour drains.
		var still: bool = f.id == "still"
		Engine.time_scale = 0.0001 if still else 1.0
		# No leaves fall inside a cave.
		leaves = falling.get("multimesh")
		open_sky = move_toward(open_sky, 0.0 if _in_cave(f.at) else 1.0, 1.0 if jump else every / 24.0)
		leaves.visible_instance_count = int(leaves.instance_count * open_sky)
		falling.visible = f.id != "widow" and f.id != "title"
		if drawn == 0 or f.cut or not still:
			falling.position = (f.at as Vector3) - Vector3.UP * 2.0
		if jump:
			for k in 2:
				await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		w.get_viewport().get_texture().get_image().save_jpg(out.path_join("%05d.jpg" % i), 0.93)
		drawn += 1
		if drawn == 5:
			began = Time.get_ticks_msec()
		elif drawn % 100 == 0:
			print("frame %d, %.2f s each" % [i, (Time.get_ticks_msec() - began) / 1000.0 / (drawn - 5)])
	w.get_tree().quit()


func _in_cave(at: Vector3) -> bool:
	var best := 1e9
	var found := false
	for way: Dictionary in w.ways:
		for q: Array in way.points:
			var far := Vector2(at.x - q[0], at.z - q[1]).length()
			if far < best:
				best = far
				found = way.kind == "cave"
	for id: String in w.places:
		if Vector2(at.x - w.places[id].x, at.z - w.places[id].z).length() < float(w.places[id].radius):
			return w.places[id].kind == "cave"
	return found


## The arc round the Arch brushes one of its trunks. Lean away from both without changing the timing.
func _mind_the_arch() -> void:
	var gate: Vector3 = w.spot("gate")
	for f in frames:
		if f.id != "gate" and f.id != "":
			continue
		for side: float in [-6.6, 6.6]:
			var trunk := gate + Basis(Vector3.UP, -0.57) * Vector3(side, 0, 0)
			var off := Vector2(f.at.x - trunk.x, f.at.z - trunk.z)
			if off.length() < 6.0:
				var step := off.normalized() * (6.0 - off.length()) * 0.55
				f.at += Vector3(step.x, 0, step.y)
				f.look += Vector3(step.x, 0, step.y)


## Where the camera would whip round, the turn is spread over more frames.
func _steady() -> void:
	var start := 0
	for i in range(1, frames.size() + 1):
		if i == frames.size() or frames[i].cut:
			_steady_shot(start, i)
			start = i


func _steady_shot(from: int, to: int) -> void:
	var yaw := PackedFloat32Array()
	var pitch := PackedFloat32Array()
	for i in range(from, to):
		var aim: Vector3 = (frames[i].look as Vector3) - (frames[i].at as Vector3)
		var turn := atan2(aim.x, aim.z)
		yaw.append(turn if yaw.is_empty() else yaw[-1] + angle_difference(yaw[-1], turn))
		pitch.append(atan2(aim.y, Vector2(aim.x, aim.z).length()))
	var calm := deg_to_rad(95.0) / FPS
	var touched := {}
	for turn in 400:
		var worst := 0
		for i in range(1, yaw.size() - 1):
			if absf(yaw[i + 1] - yaw[i]) > calm:
				worst += 1
				for k in range(maxi(1, i - 9), mini(yaw.size() - 1, i + 11)):
					touched[k] = true
		if worst == 0:
			break
		var next := yaw.duplicate()
		for k: int in touched:
			next[k] = (yaw[k - 1] + yaw[k] * 2.0 + yaw[k + 1]) * 0.25
		yaw = next
	for k: int in touched:
		var flat := Vector3(sin(yaw[k]), 0, cos(yaw[k])) * cos(pitch[k])
		frames[from + k].look = (frames[from + k].at as Vector3) + (flat + Vector3.UP * sin(pitch[k])) * 9.0
