class_name BrannocRoom
extends BossRoom
## Brannoc's shipyard: a flat yard in the town with whole ships on berths round it, two cranes, and a
## half-built ship in a dry dock at the back (specs/salt-court/brannoc.md). The party comes from +Z.
## Ships, chains and flying pieces are drawn on every machine from what HarbourBrannoc says. Stand-in
## shapes until the real art comes.

const DATA := preload("res://data/dungeons/salt_court/bosses/brannoc.tres")
## Half the width of the yard, its front and back, and the back and bottom of the dry dock.
const HALF := 24.5
const TOP := 20.0
const LOW_END := -21.0
const BACK := -34.5
const DEEP := -4.0
const EDGE := 23.4
## x, turn, z of the berths round the yard, and of the ships that lie in it from the start.
const BERTHS: Array[Vector3] = [Vector3(-29.0, 0.0, -10.0), Vector3(-29.0, 0.0, 6.0), Vector3(29.0, 0.0, -10.0), Vector3(29.0, 0.0, 6.0), Vector3(-15.0, PI * 0.5, 27.0), Vector3(15.0, PI * 0.5, 27.0)]
const FIRST_SHIPS: Array[Vector3] = [Vector3(-10, 1.2, 6), Vector3(11, -1.0, 2)]
const GREAT_AT := Vector3(0, 0, -28.0)
const HULL_SIZE := Vector3(3.2, 2.6, 9.0)
const PLANKS := Color(0.34, 0.27, 0.2, 2.0 + Sculpt.Stuff.PLANKS)
const TIMBER := Color(0.3, 0.24, 0.18)
const HOT := Color(1.0, 0.35, 0.12)
## A new ship hangs this high on the crane before it is set down.
const CRANE_DROP := 9.0
## How long a fallen piece lies there.
const PIECE_LIES := 4.0
const PIECE_KINDS := 3

var _ships: Dictionary[int, StaticBody3D] = {}
var _marks: Dictionary[int, Telegraph] = {}
var _ship_chains: Dictionary[int, ChainLine] = {}
var _hook_chains: Dictionary[Player, ChainLine] = {}
var _pieces: Dictionary[int, Node3D] = {}
var _in_air: Dictionary[int, HarbourBrannoc.Piece] = {}
## One finished ship and one of each piece, copied when needed.
var _patterns: Dictionary[String, Node3D] = {}


func build() -> void:
	size = Vector2(HALF * 2.0, 50.0)
	entry = Vector3(0, 0.2, 25)
	exit = Vector3(0, 0, 25)
	_make_patterns()
	_yard()
	_dock()
	_dress()
	var b := HarbourBrannoc.new()
	b.room = self
	add_boss(b, DATA, Vector3(0, 0.1, -9), 18.0)
	seal_door(Vector3(0, 0, TOP + 0.4), HALF * 2.0)
	for side: float in [-1.0, 1.0]:
		seal_door(Vector3(side * HALF, 0, (TOP + LOW_END) * 0.5), TOP - LOW_END, 90.0)
	if Net.is_authority():
		b._on_reset()


# ---------------------------------------------------------------- places

## Inside the yard, `margin` metres from its edge.
static func in_yard(p: Vector3, margin: float = 5.5) -> Vector3:
	return Vector3(clampf(p.x, margin - HALF, HALF - margin), 0, clampf(p.z, LOW_END + margin, TOP - margin))


## Keeps your own character in the yard during the fight. Someone far away is brought in.
func hold(p: Player) -> void:
	var at := to_local(p.global_position)
	if absf(at.y) > 12.0 or absf(at.x) > HALF + BossBase.LEFT_BEHIND or at.z > TOP + BossBase.LEFT_BEHIND or at.z < BACK - 6.0:
		p.velocity = Vector3.ZERO
		p.external_velocity = Vector3.ZERO
		p.global_position = to_global(Vector3(randf_range(-2.0, 2.0), 0.3, 17.0))
		Game.announce("The fight has begun. You are brought in.", Color(0.8, 0.9, 1.0))
		return
	var inside := Vector3(clampf(at.x, -EDGE, EDGE), at.y, clampf(at.z, LOW_END + 0.6, TOP - 0.6))
	if inside != at:
		p.global_position = to_global(inside)


# ---------------------------------------------------------------- every machine

func _process(_delta: float) -> void:
	var b := boss as HarbourBrannoc
	if b == null or not is_instance_valid(b):
		return
	_draw_ships(b)
	_draw_pieces(b)
	_draw_hooks(b)


func _physics_process(_delta: float) -> void:
	var b := boss as HarbourBrannoc
	var me := get_tree().get_first_node_in_group(&"player") as Player
	if b == null or not is_instance_valid(b) or not b.is_engaged or b.is_dead or me == null or me.is_dead or me.flying:
		return
	# Being pulled is up to your own machine, so it never stutters.
	if me.auras.has(HarbourBrannoc.HOOKED):
		me.drift_toward(b.global_position, b.f("hook_pull_speed"), 0.5, 0.1)


func _draw_ships(b: HarbourBrannoc) -> void:
	var here: Dictionary[int, bool] = {}
	var chained: Dictionary[int, bool] = {}
	var slide := b.f("haul_slide")
	for h in b.hauls:
		here[h.id] = true
		chained[h.id] = true
		var ship := _ship(h.id)
		if h.t >= 0.0:
			ship.collision_layer = 0
		_lay(ship, h.at(slide), h.turn(slide))
		if h.t < 0.0 and not _marks.has(h.id):
			_marks[h.id] = _mark(h, b)
		_chain_to(h.id, b, ship.to_global(Vector3(0, 1.5, -HULL_SIZE.z * 0.45)), h.t >= 0.0)
	for id in b.ships:
		here[id] = true
		var s := b.ships[id]
		var fresh := not _ships.has(id)
		var ship := _ship(id)
		if ship.collision_layer == 0:
			_lay(ship, Vector3(s.x, 0, s.z), s.y)
			ship.collision_layer = EnemyBase.LAYER_WORLD
			_step_aside(s)
			if fresh and s in BERTHS and b.is_engaged:
				var hull := ship.get_node(^"look") as Node3D
				hull.position.y = CRANE_DROP
				hull.create_tween().tween_property(hull, "position:y", 0.0, 2.5).set_trans(Tween.TRANS_SINE)
	for id: int in b.harpooned:
		var great := id == HarbourBrannoc.GREAT_SHIP
		if not great and not _ships.has(id):
			continue
		chained[id] = true
		var at := to_global(GREAT_AT + Vector3(0, 2.5, 0)) if great else _ships[id].to_global(Vector3(0, 1.5, 0))
		_chain_to(id, b, at, true)
		if not great:
			# It shakes until he pulls.
			(_ships[id].get_node(^"look") as Node3D).rotation = Vector3(0, 0, sin(Game.time * 47.0) * 0.05)
	for id: int in _ship_chains.keys():
		if not chained.has(id):
			_ship_chains[id].queue_free()
			_ship_chains.erase(id)
			_marks.erase(id)
	for id: int in _ships.keys():
		if not here.has(id):
			_ship_breaks(_ships[id])
			_ships.erase(id)


func _chain_to(id: int, b: HarbourBrannoc, end: Vector3, tight: bool) -> void:
	if not _ship_chains.has(id):
		_ship_chains[id] = ChainLine.new(2.2)
		add_child(_ship_chains[id])
	_ship_chains[id].stretch(b.center() + Vector3(0, 1.5, 0), end, 0.1 if tight else 1.5, HOT)


func _ship(id: int) -> StaticBody3D:
	if _ships.has(id):
		return _ships[id]
	var body := StaticBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = HULL_SIZE
	shape.shape = box
	shape.position.y = HULL_SIZE.y * 0.5
	body.add_child(shape)
	add_child(body)
	# He wades through his own ships. Only you need to walk round them.
	body.add_collision_exception_with(boss)
	var look := _copy("yard_ship")
	look.name = "look"
	body.add_child(look)
	_ships[id] = body
	return body


static func _lay(ship: Node3D, at: Vector3, turn: float) -> void:
	ship.position = at
	ship.rotation = Vector3(0, turn, 0)


## The line a ship will take.
func _mark(h: HarbourBrannoc.Haul, b: HarbourBrannoc) -> Telegraph:
	var end := h.to + h.way() * HULL_SIZE.z * 0.5
	var t := Telegraph.new()
	t.shape = Telegraph.Shape.LINE
	t.radius = h.from.distance_to(end)
	t.width = b.f("haul_width")
	t.duration = b.f("haul_cast")
	add_child(t)
	t.position = h.from + Vector3(0, 0.03, 0)
	t.rotation.y = h.last_turn()
	return t


## A ship that comes to rest on you puts you beside it.
func _step_aside(s: Vector3) -> void:
	var me := get_tree().get_first_node_in_group(&"player") as Player
	if me == null or me.flying:
		return
	var at := to_local(me.global_position)
	var q := Vector2(at.x - s.x, at.z - s.z).rotated(s.y)
	if absf(q.x) > HULL_SIZE.x * 0.5 + 0.5 or absf(q.y) > HULL_SIZE.z * 0.5 + 0.5 or absf(at.y) > 3.0:
		return
	q.x = (HULL_SIZE.x * 0.5 + 0.7) * (1.0 if q.x >= 0.0 else -1.0)
	q = q.rotated(-s.y)
	me.global_position = to_global(Vector3(s.x + q.x, 0.2, s.z + q.y))


## The pieces that fly are separate; this is the dust and splinters where it stood.
func _ship_breaks(ship: StaticBody3D) -> void:
	for along: float in [-3.0, 0.0, 3.0]:
		_dust(ship.to_global(Vector3(0, 1.2, along)), 3.0)
	ship.queue_free()


## Effects reach friends from the host by themselves.
func _dust(at: Vector3, wide: float) -> void:
	if Net.is_authority():
		Fx.burst(self, at, Color(0.6, 0.45, 0.3), wide)


# ---------------------------------------------------------------- pieces in the air

func _draw_pieces(b: HarbourBrannoc) -> void:
	for p in b.pieces:
		if _pieces.has(p.id):
			if is_instance_valid(_pieces[p.id]):
				_fly(p, _pieces[p.id])
			continue
		var made := _copy("yard_piece_%d" % (p.id % PIECE_KINDS + 1))
		add_child(made)
		_pieces[p.id] = made
		_in_air[p.id] = p
		made.position = p.from
		var t := Telegraph.new()
		t.shape = Telegraph.Shape.CIRCLE
		t.radius = b.f("piece_radius")
		t.duration = p.flight()
		add_child(t)
		# Circles that overlap must not flicker.
		t.position = p.lands() + Vector3(0, 0.03 + 0.004 * (p.id % 8), 0)
	for id: int in _pieces.keys():
		if b.pieces.has(_in_air[id]):
			continue
		var made := _pieces[id]
		if is_instance_valid(made) and not made.has_meta(&"down"):
			# Gone from the list at the end of its flight: it lands. Any earlier, the fight was reset.
			if _in_air[id].t > _in_air[id].flight() * 0.8:
				_come_down(_in_air[id], made)
			else:
				made.queue_free()
		_pieces.erase(id)
		_in_air.erase(id)


func _fly(p: HarbourBrannoc.Piece, made: Node3D) -> void:
	if made.has_meta(&"down"):
		return
	made.position = p.at(minf(p.t, p.flight()))
	made.rotation = _spin(p) * p.t
	if p.t >= p.flight():
		_come_down(p, made)


static func _spin(p: HarbourBrannoc.Piece) -> Vector3:
	return Vector3(2.0 + p.id % 3, 1.0 + p.id % 2, 1.5 - p.id % 4)


## BR9: from here it is a loose thing that bounces, rolls and lies there. It hurts nobody.
func _come_down(p: HarbourBrannoc.Piece, made: Node3D) -> void:
	var at := made.global_transform
	_dust(at.origin + Vector3(0, 0.4, 0), 2.5)
	var body := RigidBody3D.new()
	body.collision_layer = 0
	body.collision_mask = EnemyBase.LAYER_WORLD
	body.mass = 40.0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.6, 0.6, 2.4)
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	body.global_transform = at.translated(Vector3(0, 0.9, 0))
	made.set_meta(&"down", true)
	made.reparent(body)
	var speed := p.speed + Vector3(0, -p.gravity * p.flight(), 0)
	body.linear_velocity = global_basis * Vector3(speed.x * 0.45, -speed.y * 0.25, speed.z * 0.45)
	body.angular_velocity = _spin(p)
	var tw := body.create_tween()
	tw.tween_interval(PIECE_LIES)
	tw.tween_property(made, "scale", Vector3.ONE * 0.01, 0.6)
	tw.tween_callback(body.queue_free)


func _draw_hooks(b: HarbourBrannoc) -> void:
	for m in Party.members(get_tree()):
		if b.is_engaged and not m.is_dead and m.auras.has(HarbourBrannoc.HOOKED):
			if not _hook_chains.has(m):
				_hook_chains[m] = ChainLine.new(1.3)
				add_child(_hook_chains[m])
			_hook_chains[m].stretch(b.center(), m.center(), 0.1, Color(1.0, 0.3, 0.1))
		elif _hook_chains.has(m):
			_hook_chains[m].queue_free()
			_hook_chains.erase(m)


# ---------------------------------------------------------------- rough shapes

func _make_patterns() -> void:
	_pattern("yard_ship", _rough_ship)
	for i in PIECE_KINDS:
		_pattern("yard_piece_%d" % (i + 1), _rough_piece.bind(i))


func _pattern(id: String, rough: Callable) -> void:
	var n := Node3D.new()
	ArtSlot.prop(n, id, rough.bind(n))
	_patterns[id] = n


func _copy(id: String) -> Node3D:
	return _patterns[id].duplicate() as Node3D


func _exit_tree() -> void:
	for id in _patterns:
		if is_instance_valid(_patterns[id]):
			_patterns[id].queue_free()


func _yard() -> void:
	var k := kit()
	var c: Array[Vector3] = [Vector3(-HALF, 0, TOP + 0.2), Vector3(HALF, 0, TOP + 0.2), Vector3(HALF, 0, LOW_END), Vector3(-HALF, 0, LOW_END)]
	k.slab(c, 1.0, LayoutKit.STREET, true, false)
	# Plank ways, worn by the ships that slid over them.
	for z: float in [-10.0, 6.0]:
		c = [Vector3(-HALF, 0.02, z + 2.6), Vector3(HALF, 0.02, z + 2.6), Vector3(HALF, 0.02, z - 2.6), Vector3(-HALF, 0.02, z - 2.6)]
		k.slab(c, 0.05, PLANKS, false, false)
	c = [Vector3(-3.0, 0.025, TOP), Vector3(3.0, 0.025, TOP), Vector3(3.0, 0.025, LOW_END), Vector3(-3.0, 0.025, LOW_END)]
	k.slab(c, 0.05, PLANKS, false, false)


func _dock() -> void:
	var k := kit()
	var c: Array[Vector3] = [Vector3(-HALF, DEEP, LOW_END), Vector3(HALF, DEEP, LOW_END), Vector3(HALF, DEEP, BACK), Vector3(-HALF, DEEP, BACK)]
	k.slab(c, 1.0, LayoutKit.STONE, true, false)
	k.wall(Vector3(-HALF, DEEP, LOW_END - 0.4), Vector3(HALF, DEEP, LOW_END - 0.4), -DEEP - 0.05, 0.8, 3)
	k.rail(Vector3(-HALF, 0, LOW_END - 0.4), Vector3(HALF, 0, LOW_END - 0.4))
	for side: float in [-1.0, 1.0]:
		k.wall(Vector3(side * (HALF + 0.4), DEEP, LOW_END - 0.8), Vector3(side * (HALF + 0.4), DEEP, BACK), -DEEP - 0.05, 0.8, 3)
		k.rail(Vector3(side * (HALF + 0.4), 0, LOW_END - 0.8), Vector3(side * (HALF + 0.4), 0, BACK))
		k.lamp(Vector3(side * 25.6, 0, 14.0))
		k.lamp(Vector3(side * 25.6, 0, -19.0))
	k.commit(0.4)
	k.pool(Vector3(0, DEEP + 0.35, (LOW_END + BACK) * 0.5), Vector2(HALF * 2.0 - 1.0, LOW_END - BACK - 1.0), false)
	slot("great_ship", Vector3(GREAT_AT.x, DEEP + 1.4, GREAT_AT.z), 0.0, _rough_great_ship)


## Timber, tar and tools along the edges. The middle of the yard stays clear.
func _dress() -> void:
	for side: float in [-1.0, 1.0]:
		slot("yard_crane", Vector3(side * 26.0, 0, -2.0), 0.0 if side > 0.0 else 180.0, _rough_crane.bind(side))
	var s := Sculpt.new(41)
	s.floor_dark = 0.0
	for b in BERTHS:
		s.begin(Vector3(b.x, 0, b.z), rad_to_deg(b.y))
		for z: float in [-3.0, 0.0, 3.0]:
			s.box(Vector3(4.2, 0.28, 0.4), Vector3(0, 0.14, z), s.vary(TIMBER, 0.1))
		s.end()
	for side: float in [-1.0, 1.0]:
		Props.woodpile(s, Vector3(side * 7.5, 0, 28.0), 0.0, 6, 3)
		Props.barrel(s, Vector3(side * 25.8, 0, 12.2), 1.1)
		Props.barrel(s, Vector3(side * 26.4, 0, 13.1), 1.0)
		Props.rope_coil(s, Vector3(side * 25.7, 0, -5.0), 0.7)
		Props.anchor(s, Vector3(side * 26.2, 0, -17.0), side * 70.0, 1.5)
	s.commit(self, 0.35)


## Twice the size of the boats elsewhere, standing on its keel.
func _rough_ship(at: Node3D) -> void:
	var s := Sculpt.new(61)
	s.floor_dark = 0.0
	CourtProps.round_boat(s, Vector3(0, 0.36, 0), 0.0, HULL_SIZE.z * 0.5, Color(0.42, 0.34, 0.24))
	var look := Node3D.new()
	look.scale = Vector3.ONE * 2.0
	at.add_child(look)
	s.commit(look, 0.3)


func _rough_great_ship() -> void:
	var s := Sculpt.new(62)
	s.floor_dark = 0.0
	CourtProps.round_boat(s, Vector3.ZERO, 0.0, 6.6, Color(0, 0, 0, 0), true)
	for z: float in [-2.2, -0.7, 0.8, 2.3]:
		for side: float in [-1.0, 1.0]:
			s.tube([Vector3(side * 1.75, -0.35, z), Vector3(side * 1.1, 0.8, z)], 0.045, 0.035, TIMBER, 5)
	var look := Node3D.new()
	look.position = Vector3(GREAT_AT.x, DEEP + 1.6, GREAT_AT.z)
	look.rotation_degrees.y = 90.0
	look.scale = Vector3.ONE * 4.5
	add_child(look)
	s.commit(look, 0.4)


func _rough_crane(side: float) -> void:
	var s := Sculpt.new(63)
	s.floor_dark = 0.0
	var at := Vector3(side * 26.0, 0, -2.0)
	var top := at + Vector3(0, 10.0, 0)
	for foot: Vector3 in [Vector3(-0.8, 0, -1.6), Vector3(-0.8, 0, 1.6), Vector3(1.4, 0, 0)]:
		s.tube([at + foot * Vector3(side, 1, 1), top], 0.24, 0.18, TIMBER, 6)
	var tip := top + Vector3(side * 5.0, 1.2, 0)
	s.tube([top - Vector3(side * 3.0, 0.8, 0), tip], 0.22, 0.14, TIMBER, 6)
	Props.chain(s, tip, tip - Vector3(0, 5.0, 0))
	s.commit(self, 0.3)


## A side with ribs, a bow, or the mast with rags of sail.
func _rough_piece(at: Node3D, kind: int) -> void:
	var s := Sculpt.new(64 + kind)
	s.floor_dark = 0.0
	if kind == 2:
		s.tube([Vector3(0, 0, -1.7), Vector3(0.1, 0.05, 1.7)], 0.18, 0.1, Props.PALE_WOOD.darkened(0.2), 7)
		for i in 5:
			s.box(Vector3(1.1 - i * 0.12, 0.04, 0.34), Vector3(0.6, 0, -1.2 + i * 0.42), Color(0.42, 0.34, 0.24, 2.0 + Sculpt.Stuff.CLOTH), Vector3(0, i * 7.0 - 12.0, i * 6.0))
	else:
		var wide := 1.8 if kind == 0 else 1.2
		for i in 5:
			var x := (i - 2) * 0.42
			s.box(Vector3(0.4, 0.1, wide * 1.6 + s.rng.randf_range(-0.5, 0.5)), Vector3(x, x * x * 0.3, s.rng.randf_range(-0.2, 0.2)), s.vary(TIMBER, 0.16), Vector3(0, 0, x * 32.0))
		for z: float in [-0.8, 0.0, 0.8]:
			s.tube([Vector3(-1.0, 0.45, z), Vector3(0, 0.14, z), Vector3(1.0, 0.45, z), Vector3(1.4, 0.9, z)], 0.08, 0.05, CourtProps.WICKER, 5)
	s.commit(at, 0.3)
