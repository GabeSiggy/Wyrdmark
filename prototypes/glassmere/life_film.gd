class_name GlassmereLifeFilm
extends RefCounted
## --clip=NAME --out=DIR: films one short scene of the living forest as numbered .jpg files, 24 a second.
## --every=N saves only every Nth, for a quick look. `glassmere.tscn -- --autotest=glassmere --clip=stare`.

const FPS := 24
## Seconds of each scene.
const SCENES := {
	"path": 6.0, "deer": 5.5, "hounds": 6.0, "stilled": 7.0, "crows": 5.5, "fire": 5.0,
	"stare": 12.5, "flip": 7.5, "stand": 7.0,
}

var w: Node3D
var you: Player
var camera := Camera3D.new()
var out: String
var every: int = 1
var frame: int = 0
var saved: int = 0


func _init(forest: Node3D) -> void:
	w = forest


func run(clip: String, folder: String) -> void:
	out = folder
	DirAccess.make_dir_recursive_absolute(out)
	every = maxi(1, int(w._arg("every"))) if w._arg("every") != "" else 1
	RenderingServer.render_loop_enabled = false
	WalkMap.make(w)
	w._bring_to_life()
	you = w._stand_in()
	w.falling = _leaves()
	_no_plates()
	camera.fov = 70.0
	camera.far = 1500.0
	w.stage.add_child(camera)
	camera.make_current()
	for i in 20:
		await w.get_tree().physics_frame
	await call(&"_" + clip, float(SCENES[clip]))
	w.get_tree().quit()


func _leaves() -> Node3D:
	var falling: Node3D = (load("res://tools/creative/autumn.gd") as GDScript).new()
	falling.set(&"mode", 2)
	you.add_child(falling)
	return falling


## Runs `each(t)` every frame for some seconds and saves the pictures.
func _roll(seconds: float, each: Callable) -> void:
	var n := int(seconds * FPS)
	for i in n:
		each.call(float(i) / n)
		frame += 1
		var keep := frame % every == 0
		if keep:
			# Two drawn frames for a preview, so shadows and smoothing settle after the jump.
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			w.get_viewport().get_texture().get_image().save_jpg(out.path_join("%05d.jpg" % saved), 0.92)
			saved += 1
			if every > 1:
				RenderingServer.render_loop_enabled = false
		else:
			await w.get_tree().process_frame


func _see(at: Vector3, look: Vector3) -> void:
	camera.position = at
	camera.look_at(look)
	w.camera_eye = at if w.camera_eye != Vector3.INF else Vector3.INF


func _eye(x: float, z: float, up: float = 1.65) -> Vector3:
	return Vector3(x, w.ground_at(x, z) + up, z)


## Puts the player where the camera is, so everything reacts to the camera.
func _be_there(at: Vector3, look: Vector3) -> void:
	you.global_position = Vector3(at.x, w.ground_at(at.x, at.z) + 0.1, at.z)
	you.velocity = Vector3.ZERO
	you.camera_yaw = atan2(-(look.x - at.x), -(look.z - at.z))


func _pack(title: String) -> ForestPack:
	for p: ForestPack in w.people.packs:
		if p.pack_name == title:
			return p
	return null


## Open floor `far` metres from a point, with the most room around it.
func _room(at: Vector3, far: float) -> Vector3:
	var best := at
	var most := INF
	for i in 40:
		var p := at + Vector3(cos(i * 0.157), 0, sin(i * 0.157)) * far
		var e: float = w.edge_at(p.x, p.z)
		for s: Vector3 in w.solids:
			if Vector2(p.x - s.x, p.z - s.y).length() < s.z + 1.0:
				e = 9.0
		if e < most:
			most = e
			best = p
	return _eye(best.x, best.z)


# ------------------------------------------------------------ the scenes

func _path(seconds: float) -> void:
	var line: Array[Vector3] = []
	for way: Dictionary in w.ways:
		if [way.from, way.to] in [["cider", "kiln"], ["kiln", "cider"]]:
			for q: Array in way.points:
				line.append(Vector3(q[0], q[2], q[1]))
	var along := func(k: float) -> Vector3:
		var f := clampf(k, 0.0, 1.0) * (line.size() - 1)
		var i := mini(int(f), line.size() - 2)
		return line[i].lerp(line[i + 1], f - i)
	var look := Vector3.INF
	await _roll(seconds, func(t: float) -> void:
		var at: Vector3 = along.call(0.12 + t * 0.34)
		var ahead: Vector3 = along.call(0.12 + t * 0.34 + 0.1)
		at.y = w.ground_at(at.x, at.z) + 1.7
		_see(at, ahead + Vector3.UP * 1.9)
		_be_there(at, ahead))


func _deer(seconds: float) -> void:
	var herd: GlassmereWildlife.Herd = w.wildlife.herds[10]
	for h: GlassmereWildlife.Herd in w.wildlife.herds:
		if h.species == &"deer" and h.beasts.size() >= 3 and not h.caught and absf(h.home.x - 140.0) < 2.0:
			herd = h
	var spot := herd.home
	# From the nearest path, a little above the bank.
	var from := Vector3.INF
	for way: Dictionary in w.ways:
		for q: Array in way.points:
			var p := Vector3(q[0], q[2], q[1])
			if from == Vector3.INF or p.distance_to(spot) < from.distance_to(spot):
				from = p
	camera.fov = 50.0
	from = spot + (from - spot).normalized() * 11.0
	await _roll(seconds, func(t: float) -> void:
		var at := from.lerp(spot, smoothstep(0.1, 0.9, t) * 0.55)
		at = _eye(at.x, at.z, 1.9)
		_see(at, spot + Vector3.UP * 1.1)
		if t > 0.15:
			_be_there(at, spot))


func _hounds(seconds: float) -> void:
	var p := _pack(w.places["thorn"].name)
	var at := _room(p.global_position, 5.0)
	_be_there(at, p.global_position)
	p.members()[0].engage()
	camera.fov = 82.0
	at += Vector3.UP * 0.25
	await _roll(seconds, func(_t: float) -> void:
		var near := p.members()[0].global_position
		for m in p.members():
			if (m as ForestEnemy).has_turn():
				near = m.global_position
		var want := Basis.looking_at(near + Vector3.UP * 0.7 - at)
		camera.position = at
		camera.basis = camera.basis.orthonormalized().slerp(want, 0.07) if frame > 1 else want)


func _stilled(seconds: float) -> void:
	var p := _pack(w.places["hush"].name)
	var at := _room(p.global_position, 8.0)
	_be_there(at, p.global_position)
	p.members()[0].engage()
	var to := p.global_position - at
	var yaw := atan2(-to.x, -to.z)
	await _roll(seconds, func(t: float) -> void:
		# Look, look over your shoulder, look back.
		var turn := 2.5 * smoothstep(0.26, 0.38, t) * (1.0 - smoothstep(0.6, 0.72, t))
		camera.position = at
		camera.rotation = Vector3(-0.06, yaw + turn, 0)
		you.camera_yaw = yaw + turn)


func _crows(seconds: float) -> void:
	var p: ForestPack = null
	for q: ForestPack in w.people.packs:
		if q.members().size() > 1 and (q.members()[0] as ForestEnemy).data.id == &"kite_crow":
			p = q
	var at := _room(p.global_position, 5.0)
	_be_there(at, p.global_position)
	p.members()[0].engage()
	await _roll(seconds, func(t: float) -> void:
		var one := p.members()[0].global_position
		for m in p.members():
			if (m as ForestEnemy).flight in [ForestEnemy.Flight.WARN, ForestEnemy.Flight.DIVE]:
				one = m.global_position
		var want := Basis.looking_at(one - at - Vector3.UP * 0.6)
		camera.position = at
		camera.basis = camera.basis.orthonormalized().slerp(want, 0.15) if t > 0.0 else want)


func _fire(seconds: float) -> void:
	var p := _pack(w.places["burnt"].name)
	var one: EnemyBase = p.members()[0]
	for m in p.members():
		if (m as ForestEnemy).data.id == &"cinder_folk":
			one = m
	var spot := one.global_position
	var at := _room(spot, 7.0)
	_be_there(at, spot)
	one.engage()
	var died := [false]
	await _roll(seconds, func(t: float) -> void:
		if t > 0.16 and not died[0]:
			died[0] = true
			spot = one.global_position
			one.kill()
		_see(at + Vector3.UP * 0.4 * t, spot + Vector3.UP * 0.5))


func _stare(seconds: float) -> void:
	var at := _eye(w.places["hart"].x + 9.0, w.places["hart"].z + 1.0)
	_be_there(at, Vector3.ZERO)
	w.camera_eye = at
	w.awakening.boss_fell(&"widow")
	w.awakening.boss_fell(&"kiln")
	var start := Basis.looking_at(Vector3(-at.x, 6.0, -at.z))
	await _roll(seconds, func(t: float) -> void:
		if t > 0.06 and not w.awakening.awake:
			w.awakening.boss_fell(&"hart")
		camera.position = at
		var want := Basis.looking_at(w.awakening.face() - at)
		camera.basis = start.slerp(want, smoothstep(0.12, 0.36, t)))


func _flip(seconds: float) -> void:
	await _open()
	you.global_position = Vector3(3, w.LAKE_FLOOR + 0.2, 16)
	you.camera_yaw = 0.0
	w.camera_eye = Vector3.ZERO
	await w.get_tree().physics_frame
	w.turn_over(you)
	w.flip.eye.make_current()
	await _roll(seconds, func(_t: float) -> void:
		if not w.flip._falls and not camera.current:
			camera.make_current()
		if camera.current:
			_over_shoulder())


func _stand(seconds: float) -> void:
	await _open()
	you.global_position = Vector3(3, w.LAKE_FLOOR + 0.2, 16)
	w.camera_eye = Vector3.ZERO
	w.turn_over(you)
	w.flip.clock = w.people.life.fall_seconds * 0.55
	while w.flip._falls:
		await w.get_tree().process_frame
	for id: StringName in w.fights.queen.timers:
		w.fights.queen.timers[id] = 9999.0
	w.fights.queen.timers[&"still"] = 0.6
	camera.make_current()
	await _roll(seconds, func(t: float) -> void:
		if t > 0.3:
			you.global_position += Vector3(-2.2, 0, -1.2) / FPS
		_over_shoulder())


func _open() -> void:
	w.awakening.awake = true
	w.awakening.looking = 0.05
	w.queen_wakes()
	w.fights.queen.engage()
	w.fights.queen.cancel_cast()
	w.fights.queen.doing = StillQueen.Doing.TURNING
	for i in 10:
		await w.get_tree().process_frame


func _over_shoulder() -> void:
	var at := you.global_position + Vector3(0.9, 2.3, -4.2)
	camera.position = at
	camera.look_at(Vector3(-3, 17, 26))
	w.camera_eye = you.global_position + Vector3.UP * 1.6


## No names and health bars in a film.
func _no_plates() -> void:
	for plate in w.find_children("*", "VisualInstance3D", true, false):
		if plate is Label3D or plate is EnemyHealthBar:
			(plate as VisualInstance3D).layers = 0
