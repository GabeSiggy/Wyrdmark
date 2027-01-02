class_name GlassmereAwakening
extends Node
## Any three of five bosses open the lake (LF27). Then the queen in the sky looks at you, and everything
## stops (LF28). When she is done, the thorns in front of the jetties sink (LF29).

signal looked
signal opened

const HourGold := Color("ffb04a")
const HEAD_SPEED := 0.5

var w: Node3D
var life := ForestLife.load_default()
var door: LakeDoor
var thorns: Array[Node3D] = []
var spots: Dictionary[StringName, GlassmereSpot] = {}
## 0: not looking yet. Above 0: seconds left of the look.
var looking: float = 0.0
var awake: bool = false
## The queen in the sky: where she hangs when nobody is hurt, and her head.
var queen: Node3D
var neck: Node3D
var _home: Transform3D
var _pale: OmniLight3D
var _veil: ColorRect
var _tilt: float = 0.0


func _init(forest: Node3D) -> void:
	w = forest
	door = LakeDoor.new(life.bosses_needed)


func _ready() -> void:
	queen = w.queen_above
	neck = w.queen_neck
	_home = queen.transform
	# Cold light on her face, off until she wakes.
	_pale = OmniLight3D.new()
	_pale.light_color = Color("cfe6e2")
	_pale.light_energy = 0.0
	_pale.omni_range = 40.0
	_pale.light_specular = 0.0
	w.add_child(_pale)
	for id: String in w.places:
		if w.places[id].kind == "jetty":
			_grow_thorns(w.spot(id))
	_place_stand_ins()


# ------------------------------------------------------------ the thorns

func _grow_thorns(at: Vector3) -> void:
	var inwards := -Vector3(at.x, 0, at.z).normalized()
	var side := inwards.cross(Vector3.UP)
	var middle := at + inwards * 4.6
	middle.y = w.ground_at(middle.x, middle.z)
	var wall := StaticBody3D.new()
	wall.collision_layer = EnemyBase.LAYER_WORLD
	w.add_child(wall)
	wall.position = middle
	wall.basis = Basis(side, Vector3.UP, side.cross(Vector3.UP))
	var box := BoxShape3D.new()
	box.size = Vector3(17, 14, 2.2)
	var shape := CollisionShape3D.new()
	shape.shape = box
	wall.add_child(shape)
	var s := Sculpt.new(int(at.x))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	s.stuff = Sculpt.Stuff.BARK
	for k in 26:
		var x := rng.randf_range(-7.5, 7.5)
		var lean := rng.randf_range(-3.5, 3.5)
		var high := rng.randf_range(3.5, 7.0)
		var thick := rng.randf_range(0.12, 0.34)
		var line := [Vector3(x, -1.5, rng.randf_range(-0.8, 0.8)), Vector3(x + lean * 0.5, high * 0.6, rng.randf_range(-1, 1)), Vector3(x + lean, high, rng.randf_range(-0.8, 0.8)), Vector3(x + lean * 1.9, high * 0.72, rng.randf_range(-1, 1))]
		s.tube(line, thick, 0.02, s.vary(Color("2c211a"), 0.2), 7)
		for j in 7:
			var from: Vector3 = line[1].lerp(line[2], j / 7.0)
			var out := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 1), rng.randf_range(-1, 1)).normalized()
			s.tube([from, from + out * thick * 3.0], thick * 0.4, 0.004, Color("6b2a22"), 4)
	s.stuff = Sculpt.Stuff.CLOTH
	for k in 5:
		var x := rng.randf_range(-6, 6)
		s.tube([Vector3(x, 3.6, 0.9), Vector3(x + 0.1, 2.8, 1.2), Vector3(x, 1.9, 1.0)], 0.06, 0.03, Color("8c1f1c"), 4)
	s.commit(wall)
	thorns.append(wall)


func sink_thorns(seconds: float = 4.0) -> void:
	for t in thorns:
		for c in t.get_children():
			if c is CollisionShape3D:
				c.queue_free()
		if seconds <= 0.0:
			t.queue_free()
			continue
		var tw := t.create_tween()
		tw.tween_property(t, "position:y", t.position.y - 10.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_callback(t.queue_free)
	thorns.clear()


# ------------------------------------------------------------ stand-ins for the fights

func _place_stand_ins() -> void:
	for id in LakeDoor.BOSSES:
		if id in [&"hart", &"nessa", &"orchard", &"kiln"]:
			# A real fight (fights.gd). Its Hour stays behind when it falls.
			continue
		var at: Vector3 = GlassmereDressing.CELLAR + Vector3(4, 0, 2) if id == &"widow" else w.people.free_spot(String(id), 0.6)
		spots[id] = GlassmereSpot.make(w, at, "Take the Hour (stands in for the boss fight)", HourGold, func(_p: Player) -> void: boss_fell(id))
	var hole: Vector3 = w.people.free_spot("burnt", 0.55)
	GlassmereSpot.make(w, hole, "Go down into the cellar", Color("7fa0b8"), func(p: Player) -> void: _move(p, GlassmereDressing.CELLAR + Vector3(-4, 0.3, 6)))
	GlassmereSpot.make(w, GlassmereDressing.CELLAR + Vector3(-7, 0, 8), "Climb back up", Color("7fa0b8"), func(p: Player) -> void: _move(p, hole + Vector3(1.5, 0.3, 0)))


## What a boss leaves behind.
func leave_hour(id: StringName, at: Vector3) -> void:
	spots[id] = GlassmereSpot.make(w, at, "Take the Hour", HourGold, func(_p: Player) -> void: boss_fell(id))


func _move(p: Player, to: Vector3) -> void:
	p.global_position = to
	p.velocity = Vector3.ZERO


func boss_fell(id: StringName) -> void:
	if spots.has(id):
		spots[id].queue_free()
		spots.erase(id)
	# Its lantern in the sky goes out.
	for glow: Node3D in w.lanterns.get(String(id), []):
		glow.hide()
	if door.fell(id):
		begin()
	elif not door.is_open():
		Game.announce("A lantern in the sky goes out. %d more." % door.left())


# ------------------------------------------------------------ the look

func begin() -> void:
	if awake:
		return
	awake = true
	looking = life.look_seconds
	_hold(true)
	w.queen_wakes()
	Game.announce("Everything stops.", Color("cfe6e2"))
	_veil = ColorRect.new()
	_veil.color = Color(0.03, 0.07, 0.08, 0.0)
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	layer.add_child(_veil)


## Time stands still for everything that isn't a player.
func _hold(on: bool) -> void:
	if w.falling != null:
		w.falling.mode = 1 if on else 2
	if w.wildlife != null:
		if on:
			w.wildlife.stop_and_stare(queen.global_position)
		else:
			w.wildlife.stopped = false
	for pack: ForestPack in w.people.packs:
		pack.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	for fire in get_tree().get_nodes_in_group(LeafFire.FIRES):
		fire.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	w.drop_watch.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


## Where her head is, for cameras.
func face() -> Vector3:
	return neck.global_transform * Vector3(0, 0.9, 0.9)


func _process(delta: float) -> void:
	if not awake or w.flip != null:
		return
	var you := _you()
	var k := 0.0
	if looking > 0.0:
		looking = maxf(0.0, looking - delta)
		var t := 1.0 - looking / life.look_seconds
		# Down and closer, and for the last part she only hangs there and looks.
		k = smoothstep(0.1, 0.55, t) * (1.0 - smoothstep(0.88, 1.0, t) * 0.55)
		if _veil != null:
			_veil.color.a = 0.2 * smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.9, 1.0, t))
		_tilt = lerpf(0.0, 0.42, smoothstep(0.62, 0.8, t))
		_face(you, delta, smoothstep(0.28, 0.6, t))
		if looking == 0.0:
			_hold(false)
			if _veil != null:
				_veil.get_parent().queue_free()
			sink_thorns()
			Game.announce("The thorns at the lake let go.", HourGold)
			looked.emit()
			opened.emit()
	else:
		k = 0.45
		_tilt = lerpf(_tilt, 0.12, delta * 0.3)
		_face(you, delta, 1.0)
	_lean_in(you, k)


func _you() -> Vector3:
	if w.camera_eye != Vector3.INF:
		return w.camera_eye
	var p := get_tree().get_first_node_in_group(&"player") as Player
	return p.global_position + Vector3.UP * 1.6 if p != null else Vector3.ZERO


## How near she has come: 0 is asleep over the lake, 1 is hanging over you.
func _lean_in(you: Vector3, k: float) -> void:
	var size := lerpf(1.0, 2.1, k)
	var to := Vector3(you.x, 0, you.z) - Vector3(_home.origin.x, 0, _home.origin.z)
	var near := to.normalized() * maxf(to.length() - 23.0, 0.0)
	queen.transform = Transform3D(_home.basis.scaled(Vector3.ONE * size), _home.origin + near * k + Vector3.UP * (size - 1.0) * 14.0)
	shine(you, 16.0 * k)


## Cold light on her face, from where you are.
func shine(you: Vector3, strong: float) -> void:
	_pale.light_energy = strong
	_pale.global_position = face() + (you - face()).normalized() * 16.0


## Her body never moves. Only the head comes round, further than a neck can go.
func _face(you: Vector3, delta: float, strength: float) -> void:
	var local := (queen.global_transform.affine_inverse() * you - neck.position).normalized()
	var goal := Basis.looking_at(-local, Vector3.UP) * Basis(Vector3.FORWARD, _tilt)
	var asleep := Basis.from_euler(Vector3(0.5, 0, 0))
	var want := asleep.orthonormalized().slerp(goal.orthonormalized(), strength)
	neck.basis = neck.basis.orthonormalized().slerp(want, clampf(delta * HEAD_SPEED * 6.0, 0.0, 1.0))
