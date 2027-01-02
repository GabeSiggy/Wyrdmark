class_name GlassmereWildlife
extends Node3D
## The animals of the forest (specs/glassmere/living-forest.md LF21 to LF26). They only look and move:
## nothing here can be hit, and nothing here changes a fight. So every machine in a party may run its own.

enum Mood { CALM, LOOK, FLEE, GONE }

class Beast:
	var body: Node3D
	var joints: Dictionary
	var kind: StringName
	var at: Vector3
	var aim: Vector3
	var yaw: float = 0.0
	var speed: float = 0.0
	var turns: float = 0.0
	var wait: float = 0.0
	## 0 up, 1 down in the grass.
	var graze: float = 0.0
	## Seconds until it does what the group does: nobody reacts at the same moment (LF22).
	var late: float = 0.0
	var mood: Mood = Mood.CALM
	## Stopped for good, with leaves on its back.
	var statue: bool = false
	var height: float = 0.0

class Herd:
	var species: StringName
	var home: Vector3
	var what: Dictionary
	var beasts: Array[Beast] = []
	var mood: Mood = Mood.CALM
	var caught: bool = false
	var clock: float = 0.0
	var awake: bool = false
	var threat: Vector3
	## Owls: the trunk it sits on.
	var perch: float = 0.0

var w: Node3D
var life := ForestLife.load_default()
var herds: Array[Herd] = []
## LF28: nothing moves. Every head has turned to `stare` first.
var stopped: bool = false
var stare := Vector3.INF
var rng := RandomNumberGenerator.new()
var _look: float = 0.0
var _dangers: Array[Vector3] = []
var _players: Array[Vector3] = []


func _init(forest: Node3D) -> void:
	w = forest
	rng.seed = 2027
	name = "Wildlife"


## `posts` are where the packs stand.
func settle(posts: Array[Vector3]) -> void:
	for what in life.animals:
		var made := 0
		var tries := 0
		while made < int(what.groups) and tries < 4000:
			tries += 1
			var home := _home(StringName(what.species))
			if home == Vector3.INF or not _is_quiet(home, posts) or not _is_apart(home, what.species):
				continue
			_add(what, home)
			made += 1


func _is_quiet(at: Vector3, posts: Array[Vector3]) -> bool:
	for p in posts:
		if Vector2(at.x - p.x, at.z - p.z).length() < life.animal_gap_from_packs:
			return false
	for id: String in w.places:
		if w.places[id].kind == "boss" and Vector2(at.x - w.places[id].x, at.z - w.places[id].z).length() < float(w.places[id].radius) + 6.0:
			return false
	return true


func _is_apart(at: Vector3, species: StringName) -> bool:
	for h in herds:
		if h.home.distance_to(at) < (34.0 if h.species == species else 7.0):
			return false
	return true


func _home(species: StringName) -> Vector3:
	var way: Dictionary = w.ways[rng.randi() % w.ways.size()]
	if way.kind == "jetty":
		return Vector3.INF
	var pts: Array = way.points
	var k := rng.randi_range(1, pts.size() - 2)
	var mid := Vector3(pts[k][0], pts[k][2], pts[k][1])
	var along := Vector3(pts[k + 1][0] - pts[k - 1][0], 0, pts[k + 1][1] - pts[k - 1][1]).normalized()
	var side := along.cross(Vector3.UP) * (1.0 if rng.randf() < 0.5 else -1.0)
	var half := float(way.width) * 0.5
	var cave: bool = way.kind == "cave"
	match species:
		&"fish":
			return mid if way.kind == "creek" else Vector3.INF
		&"bat":
			return mid + Vector3.UP * 4.6 if cave else Vector3.INF
		&"bird", &"hare":
			if cave or way.kind in ["creek", "jetty"]:
				return Vector3.INF
			return _floor(mid + side * half * 0.45)
	if cave or way.kind == "jetty":
		return Vector3.INF
	var at := _floor(mid + side * (half + (3.0 if species == &"owl" else 4.6)))
	# On top of the bank beside the way, where you see it against the light.
	return at if w.edge_at(at.x, at.z) > 2.2 and at.y - mid.y < 7.5 else Vector3.INF


func _floor(at: Vector3) -> Vector3:
	return Vector3(at.x, w.ground_at(at.x, at.z), at.z)


func _add(what: Dictionary, home: Vector3) -> void:
	var h := Herd.new()
	h.species = StringName(what.species)
	h.what = what
	h.home = home
	h.caught = h.species in [&"bird", &"hare", &"fish"] and rng.randf() < life.caught_share * (1.6 if h.species == &"bird" else 1.0)
	var count := rng.randi_range(what.least, what.most)
	if h.species == &"owl":
		h.perch = _snag(home)
	for i in count:
		var b := Beast.new()
		b.kind = h.species
		if h.species == &"deer":
			b.kind = &"stag" if i == 0 and rng.randf() < 0.45 else (&"fawn" if i == count - 1 and count > 3 else &"deer")
			b.statue = i == 1
		b.body = Node3D.new()
		add_child(b.body)
		b.joints = ForestBodies.hang(b.body, b.kind, _joint)
		_settle(h, b, i)
		h.beasts.append(b)
		if b.statue:
			_leaves_on(b)
		if h.caught:
			_catch(h, b, i)
		_place(b)
	herds.append(h)


func _joint(_id: StringName, parent: Node3D, at: Vector3, turn: Vector3) -> Node3D:
	var j := Node3D.new()
	parent.add_child(j)
	j.position = at
	j.rotation_degrees = turn
	return j


func _settle(h: Herd, b: Beast, i: int) -> void:
	var a := i * 2.4 + h.home.x
	var far: float = {&"deer": 1.9, &"bird": 0.42, &"fish": 0.35, &"bat": 0.6, &"hare": 1.3}.get(h.species, 0.0) * sqrt(i)
	b.at = h.home + Vector3(cos(a), 0, sin(a)) * far
	b.yaw = a * 1.9
	b.height = 0.0
	b.mood = Mood.CALM
	b.speed = 0.0
	b.wait = rng.randf_range(0.5, 5.0)
	b.aim = b.at
	b.graze = 1.0 if rng.randf() < 0.6 else 0.0
	match h.species:
		&"fish": b.height = 0.14 + 0.1 * rng.randf()
		&"bat": b.at.y = h.home.y + rng.randf_range(-0.6, 0.5)
		&"owl": b.height = h.perch


## LF26: stopped in the middle of something.
func _catch(h: Herd, b: Beast, i: int) -> void:
	match h.species:
		&"bird":
			var a := i * 0.75
			b.at = h.home + Vector3(cos(a) * (0.6 + i * 0.28), 0, sin(a) * (0.6 + i * 0.28))
			b.height = 0.5 + i * 0.42
			b.yaw = -a
			ForestBodies.flap(b.joints, i * 0.17, 1.0)
		&"hare":
			b.height = 0.75
			ForestBodies.stride(b.joints, 0.2, 1.0, true)
			b.body.rotation.x = 0.35
		&"fish":
			if i < 3:
				b.height = 0.7 + i * 0.28
				b.body.rotation.x = 0.8 - i * 0.6


func _leaves_on(b: Beast) -> void:
	var s := Sculpt.new(5)
	s.stuff = Sculpt.Stuff.CLOTH
	for i in 16:
		var at := Vector3(rng.randf_range(-0.12, 0.12), 0.28 + 0.01 * (i % 4), rng.randf_range(-0.45, 0.5))
		s.ball(Vector3(0.07, 0.008, 0.045), at, [Color("b5541f"), Color("cf8a2c"), Color("7e2c17")][i % 3], 0.0, 1, Vector3(rng.randf_range(-20, 20), i * 40.0, rng.randf_range(-25, 25)))
	(b.joints[&"torso"] as Node3D).add_child(_shown(s))


func _shown(s: Sculpt) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = s.mesh()
	return m


## A dead trunk with a broken top for an owl. Returns how high it sits.
func _snag(at: Vector3) -> float:
	var s := Sculpt.new(int(absf(at.x) * 10.0))
	s.stuff = Sculpt.Stuff.BARK
	var tall := rng.randf_range(2.6, 3.8)
	var lean := Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))
	s.tube([Vector3(0, -0.8, 0), lean * 0.4 + Vector3.UP * tall * 0.5, lean + Vector3.UP * tall], 0.36, 0.2, Color("5a4a3c"), 11)
	for i in 6:
		var a := i * 1.05
		var root := lean + Vector3(cos(a) * 0.15, tall - 0.1, sin(a) * 0.15)
		if absf(sin(a)) > 0.3:
			s.tube([root, root + Vector3(cos(a) * 0.03, rng.randf_range(0.15, 0.5), sin(a) * 0.05)], 0.06, 0.004, Color("8a6d4c"), 4)
	s.tube([lean * 0.6 + Vector3.UP * tall * 0.62, lean * 0.6 + Vector3(0.6, tall * 0.7, 0.2), lean * 0.6 + Vector3(0.95, tall * 0.85, 0.15)], 0.1, 0.02, Color("5a4a3c"), 6)
	var shown := _shown(s)
	add_child(shown)
	shown.position = at
	shown.visibility_range_end = 90.0
	return tall


# ------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	if stopped:
		return
	_look -= delta
	if _look <= 0.0:
		_look = 0.2
		_sense()
	for h in herds:
		if h.awake:
			_live(h, delta)


## Who is near, and where the danger is: players, and enemies that walk or fight.
func _sense() -> void:
	_players.clear()
	_dangers.clear()
	for p in get_tree().get_nodes_in_group(&"party"):
		_players.append((p as Node3D).global_position)
	for e in get_tree().get_nodes_in_group(&"enemies"):
		var foe := e as EnemyBase
		if foe != null and not foe.is_dead and (foe.in_combat or (foe is Enemy and (foe as Enemy).pack is Pack and not ((foe as Enemy).pack as Pack).patrol_points.is_empty())):
			_dangers.append(foe.global_position)
	for h in herds:
		var near := INF
		for p in _players:
			near = minf(near, p.distance_to(h.home))
			for b in h.beasts:
				if h.mood != Mood.GONE:
					near = minf(near, p.distance_to(b.at))
		var was := h.awake
		h.awake = near < life.animal_awake_metres
		if was != h.awake:
			for b in h.beasts:
				b.body.visible = h.awake and h.mood != Mood.GONE
		if h.awake:
			_judge(h)


## LF23: look first, then leave.
func _judge(h: Herd) -> void:
	if h.species == &"owl" or h.mood == Mood.FLEE or h.mood == Mood.GONE:
		return
	var near := INF
	var middle := Vector3.ZERO
	for b in h.beasts:
		middle += b.at / h.beasts.size()
	for p in _players:
		if p.distance_to(middle) < near:
			near = p.distance_to(middle)
			h.threat = p
	if h.caught:
		if near < life.caught_wakes_metres:
			h.caught = false
			_go(h, Mood.FLEE)
		return
	if h.species != &"fox":
		for d in _dangers:
			if d.distance_to(middle) < (life.patrol_sign_metres if h.species == &"bird" else float(h.what.notice) * 0.8):
				h.threat = d
				_go(h, Mood.FLEE)
				return
	if near < float(h.what.flee):
		_go(h, Mood.FLEE)
	elif near < float(h.what.notice) and h.mood == Mood.CALM:
		_go(h, Mood.LOOK)
	elif near > float(h.what.notice) * 1.25 and h.mood == Mood.LOOK:
		_go(h, Mood.CALM)


func _go(h: Herd, mood: Mood) -> void:
	h.mood = mood
	h.clock = 0.0
	for i in h.beasts.size():
		h.beasts[i].late = (0.07 if h.species in [&"bird", &"fish", &"bat"] else 0.22) * i + rng.randf() * 0.15


func _live(h: Herd, delta: float) -> void:
	h.clock += delta
	if h.mood == Mood.GONE:
		if h.clock > life.come_back_seconds and _far_from_all(h.home, 38.0):
			h.mood = Mood.CALM
			for i in h.beasts.size():
				_settle(h, h.beasts[i], i)
				h.beasts[i].body.visible = true
		return
	if h.caught:
		return
	for i in h.beasts.size():
		var b := h.beasts[i]
		if b.statue:
			continue
		b.late -= delta
		if b.late <= 0.0 and b.mood != h.mood:
			b.mood = h.mood
			if b.mood == Mood.FLEE:
				_choose_way_out(h, b, i)
		match h.species:
			&"deer", &"hare", &"fox": _on_legs(h, b, i, delta)
			&"bird", &"bat": _on_wings(h, b, i, delta)
			&"owl": _on_perch(b, delta)
			&"fish": _in_water(h, b, i, delta)
		_place(b)
	if h.mood == Mood.FLEE and h.clock > 9.0 and h.species != &"fox":
		_go(h, Mood.GONE)
		for b in h.beasts:
			b.body.visible = b.statue


func _far_from_all(at: Vector3, metres: float) -> bool:
	for p in _players:
		if p.distance_to(at) < metres:
			return false
	return true


func _place(b: Beast) -> void:
	b.body.position = b.at + Vector3.UP * b.height
	b.body.rotation.y = b.yaw


## Up into the trees and away from you.
func _choose_way_out(h: Herd, b: Beast, i: int) -> void:
	var away := b.at - h.threat
	away.y = 0.0
	away = away.normalized()
	var best := away
	var score := -INF
	for k in 9:
		var way := away.rotated(Vector3.UP, (k - 4) * 0.3)
		var at := b.at + way * 14.0
		var s: float = minf(w.edge_at(at.x, at.z), 12.0) - absf(k - 4.0) * 0.8 - absf(w.ground_at(at.x, at.z) - b.at.y) * 0.4
		if s > score:
			score = s
			best = way
	b.aim = b.at + best * 60.0 + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 4.0
	b.wait = 0.0


func _turn_to(b: Beast, point: Vector3, rate: float, delta: float) -> float:
	var to := point - b.at
	var want := atan2(-to.x, -to.z)
	var off := angle_difference(b.yaw, want)
	b.yaw += clampf(off, -rate * delta, rate * delta)
	return off


func _on_legs(h: Herd, b: Beast, i: int, delta: float) -> void:
	var top: float = h.what.speed
	var want := 0.0
	var head_up := 1.0
	var watch := Vector3.INF
	match b.mood:
		Mood.CALM:
			b.wait -= delta
			if b.wait <= 0.0:
				# The first one decides, the others drift after it (LF22).
				var lead := h.home if i == 0 else h.beasts[0].at
				b.aim = _floor(lead + Vector3(rng.randf_range(-3.2, 3.2), 0, rng.randf_range(-3.2, 3.2)))
				if absf(b.aim.y - b.at.y) > 1.6:
					b.aim = b.at
				b.wait = rng.randf_range(3.0, 9.0)
				b.graze = 1.0 if rng.randf() < 0.7 else 0.0
			if Vector2(b.aim.x - b.at.x, b.aim.z - b.at.z).length() > 0.5:
				want = 0.75
			head_up = 1.0 - b.graze if want == 0.0 else 0.6
		Mood.LOOK:
			watch = h.threat
			b.wait = 1.0
		Mood.FLEE:
			want = top
			if h.species == &"hare" and fmod(h.clock, 0.9) < 0.45:
				b.aim += (b.aim - b.at).normalized().cross(Vector3.UP) * delta * 90.0 * (1.0 if int(h.clock / 1.8) % 2 == 0 else -1.0)
	if h.species == &"fox":
		want = _follow(h, b, delta)
		watch = h.threat if want < 0.1 and b.mood != Mood.CALM else Vector3.INF
		head_up = 1.0
	b.speed = move_toward(b.speed, want, delta * (16.0 if want > 2.0 else 3.0))
	if b.speed > 0.05:
		_turn_to(b, b.aim, 2.2 + b.speed * 0.5, delta)
		var way := Vector3(-sin(b.yaw), 0, -cos(b.yaw))
		var next := b.at + way * b.speed * delta + _dodge(b.at, way) * delta * b.speed * 0.8
		b.at = _floor(next)
	# Lean with the hill.
	var ahead := Vector3(-sin(b.yaw), 0, -cos(b.yaw)) * 0.5
	var rise: float = w.ground_at(b.at.x + ahead.x, b.at.z + ahead.z) - w.ground_at(b.at.x - ahead.x, b.at.z - ahead.z)
	var hard := clampf(b.speed / 9.0, 0.0, 1.0)
	b.turns += delta * (b.speed * 0.34 if b.speed > 2.0 else b.speed * 0.75)
	b.body.rotation.x = lerpf(b.body.rotation.x, clampf(atan(rise), -0.6, 0.6) * 0.8, minf(1.0, delta * 6.0))
	ForestBodies.stride(b.joints, b.turns, maxf(hard, 0.18 if b.speed > 0.05 else 0.0), b.speed > 5.0)
	var bound := maxf(0.0, sin(b.turns * TAU)) if b.speed > 5.0 else 0.0
	b.height = bound * (0.34 if h.species == &"deer" else 0.16)
	(b.joints[&"torso"] as Node3D).rotation.x = cos(b.turns * TAU) * 0.16 * hard
	_hold_head(b, head_up, watch, hard, delta)
	var tail: Node3D = b.joints[&"tail"]
	tail.rotation.x = lerpf(tail.rotation.x, 1.5 if h.species == &"deer" and b.mood == Mood.FLEE else (0.35 * hard if h.species == &"fox" else 0.0), minf(1.0, delta * 6.0))
	tail.rotation.y = sin(h.clock * 2.0 + i) * 0.12


func _hold_head(b: Beast, up: float, watch: Vector3, hard: float, delta: float) -> void:
	var neck: Node3D = b.joints[&"neck"]
	var head: Node3D = b.joints[&"head"]
	var low := -1.55 if b.kind in [&"deer", &"stag", &"fawn"] else -0.95
	var turn := 0.0
	if watch != Vector3.INF:
		var to := watch - b.at
		turn = clampf(angle_difference(b.yaw, atan2(-to.x, -to.z)), -1.5, 1.5)
	var k := minf(1.0, delta * (7.0 if watch != Vector3.INF else 2.5))
	neck.rotation.x = lerpf(neck.rotation.x, lerpf(low, 0.12, up) - 0.45 * hard, k)
	head.rotation.x = lerpf(head.rotation.x, lerpf(0.5, 0.0, up) + 0.35 * hard, k)
	neck.rotation.y = lerpf(neck.rotation.y, turn * 0.55, k)
	head.rotation.y = lerpf(head.rotation.y, turn * 0.45, k)


## LF24: along the bank beside you, never closer than `flee`. Returns how fast it wants to go.
func _follow(h: Herd, b: Beast, _delta: float) -> float:
	if _players.is_empty() or b.mood == Mood.CALM:
		return 0.0 if b.at.distance_to(h.home) < 2.0 else 1.5
	var p := h.threat
	var gap := b.at.distance_to(p)
	if gap < float(h.what.flee):
		b.aim = b.at + (b.at - p).normalized() * 8.0
		return h.what.speed
	if gap > float(h.what.flee) * 1.9:
		b.aim = p
		# It stays on the bank: the path is yours.
		if w.edge_at(b.at.x, b.at.z) < 2.0:
			b.aim = b.at + (b.at - p).normalized() * 4.0
		return float(h.what.speed) * 0.6
	return 0.0


func _dodge(at: Vector3, way: Vector3) -> Vector3:
	var push := Vector3.ZERO
	var cell := Vector2i(floori(at.x / 8.0), floori(at.z / 8.0))
	for dx in 3:
		for dz in 3:
			for t in w.trunks.get(cell + Vector2i(dx - 1, dz - 1), PackedVector2Array()):
				var off := Vector3(at.x - t.x, 0, at.z - t.y)
				if off.length() < 3.2 and off.dot(way) < 0.0:
					push += off.normalized() * (3.2 - off.length())
	return push


func _on_wings(h: Herd, b: Beast, i: int, delta: float) -> void:
	var bat := h.species == &"bat"
	if b.mood != Mood.FLEE and not bat:
		# On the ground: hop, peck, look.
		b.wait -= delta
		if b.wait <= 0.0:
			b.wait = rng.randf_range(0.6, 3.0)
			b.aim = _floor(h.home + Vector3(rng.randf_range(-1.6, 1.6), 0, rng.randf_range(-1.6, 1.6)))
		var hop := Vector2(b.aim.x - b.at.x, b.aim.z - b.at.z).length()
		if hop > 0.15 and b.mood == Mood.CALM:
			_turn_to(b, b.aim, 9.0, delta)
			b.at = _floor(b.at.move_toward(b.aim, delta * 0.9))
			b.height = absf(sin(h.clock * 11.0 + i)) * 0.07
		else:
			b.height = 0.0
		var peck := maxf(0.0, sin(h.clock * 7.0 + i * 1.7)) if b.mood == Mood.CALM else 0.0
		(b.joints[&"torso"] as Node3D).rotation.x = -peck * 0.8
		ForestBodies.flap(b.joints, 0.0, 0.0)
		return
	b.turns += delta * (9.0 if bat else 6.5)
	ForestBodies.flap(b.joints, b.turns + i * 0.13, 1.0, 0.95)
	(b.joints[&"torso"] as Node3D).rotation.x = 0.25
	if bat:
		# Loops under the roof. Close by, they scatter along it.
		var wide := 1.3 + 0.35 * i if b.mood != Mood.FLEE else 4.5
		var a := h.clock * (1.5 + 0.1 * i) + i * 1.1
		var goal := h.home + Vector3(cos(a) * wide, sin(a * 1.7 + i) * 0.5, sin(a * 1.3) * wide)
		_turn_to(b, goal, 12.0, delta)
		b.at = b.at.lerp(goal, minf(1.0, delta * 3.0))
		if b.mood == Mood.FLEE and h.clock > 4.0:
			_go(h, Mood.CALM)
			b.mood = Mood.CALM
		return
	# A burst, then a long curve over the trees.
	b.speed = move_toward(b.speed, float(h.what.speed) + 0.25 * i, delta * 22.0)
	_turn_to(b, b.aim + Vector3(sin(h.clock * 1.3 + i) * 9.0, 0, cos(h.clock * 1.1) * 9.0), 3.2, delta)
	b.at += Vector3(-sin(b.yaw), 0, -cos(b.yaw)) * b.speed * delta
	b.height += delta * (5.5 - minf(h.clock, 4.0) * 0.5)


## LF25: only the head moves, and it goes too far.
func _on_perch(b: Beast, delta: float) -> void:
	var head: Node3D = b.joints[&"head"]
	if _players.is_empty():
		return
	var to := _players[0] - b.at
	var want := angle_difference(b.yaw, atan2(-to.x, -to.z))
	# It never turns its body. It takes the long way round when it must.
	head.rotation.y += clampf(want - head.rotation.y, -2.6 * delta, 2.6 * delta)
	head.rotation.z = 0.45 * smoothstep(6.0, 3.0, to.length())


func _in_water(h: Herd, b: Beast, i: int, delta: float) -> void:
	var fast := b.mood == Mood.FLEE
	if b.height > 0.34:
		# It was caught above the water: now it falls back in.
		b.height = maxf(0.16, b.height - delta * 4.0)
		b.body.rotation.x = -0.7
	else:
		b.body.rotation.x = 0.0
	b.wait -= delta
	if b.wait <= 0.0 and not fast:
		b.wait = rng.randf_range(1.0, 4.0)
		b.aim = h.home + Vector3(rng.randf_range(-1.4, 1.4), 0, rng.randf_range(-1.4, 1.4))
	b.speed = move_toward(b.speed, float(h.what.speed) if fast else (0.35 if b.at.distance_to(b.aim) > 0.3 else 0.06), delta * 20.0)
	_turn_to(b, b.aim, 9.0 if fast else 2.0, delta)
	var next := _floor(b.at + Vector3(-sin(b.yaw), 0, -cos(b.yaw)) * b.speed * delta)
	# Never onto the bank.
	if w.edge_at(next.x, next.z) < -0.7:
		b.at = next
	elif fast:
		b.aim = b.at + (b.aim - b.at).rotated(Vector3.UP, 0.8 if i % 2 == 0 else -0.8)
	b.turns += delta * (1.5 + b.speed * 2.5)
	(b.joints[&"tail"] as Node3D).rotation.y = sin(b.turns * TAU) * 0.55
	if fast and h.clock > 5.0:
		_go(h, Mood.CALM)


## LF28: every head turns the same way, then nothing moves.
func stop_and_stare(at: Vector3) -> void:
	stare = at
	for h in herds:
		for b in h.beasts:
			if not b.joints.has(&"head") or h.mood == Mood.GONE or b.statue:
				continue
			var to := at - b.at
			var turn := angle_difference(b.yaw, atan2(-to.x, -to.z))
			if b.joints.has(&"neck"):
				(b.joints[&"neck"] as Node3D).rotation = Vector3(0.3, clampf(turn, -1.6, 1.6) * 0.5, 0)
				(b.joints[&"head"] as Node3D).rotation = Vector3(0.35, clampf(turn, -1.6, 1.6) * 0.5, 0)
			elif h.species == &"owl":
				(b.joints[&"head"] as Node3D).rotation = Vector3(0.5, turn, 0)
	stopped = true
