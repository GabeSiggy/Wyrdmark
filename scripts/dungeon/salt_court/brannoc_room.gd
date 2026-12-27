class_name BrannocRoom
extends BossRoom
## The strand: a beach inside the city, from the harbour quay down to an inlet (specs/salt-court/
## brannoc.md). The party comes from +Z, the sea lies at -Z. Ships, chains and warnings are drawn on
## every machine from what HarbourBrannoc says. Stand-in shapes until the real art comes.

const DATA := preload("res://data/dungeons/salt_court/bosses/brannoc.tres")
## Half the width between the side quays, the top of the sand, its low end, and the back of the inlet.
const HALF := 24.5
const TOP := 20.0
const LOW_END := -20.0
const BACK := -36.0
const FALL := 2.0
const DEEP := -5.0
const EDGE := 22.5
## x, turn, z of the wrecks that lie there from the start.
const FIRST_WRECKS: Array[Vector3] = [Vector3(-10, 1.2, 7), Vector3(11, -1.0, 4)]
const SAND := Color(0.42, 0.38, 0.31, 2.0 + Sculpt.Stuff.SAND)
const WET_SAND := Color(0.27, 0.26, 0.23, 2.0 + Sculpt.Stuff.SAND)
const WEED_LINE := -4.0
const HULL_SIZE := Vector3(2.8, 2.6, 7.0)
const PLANKS := Color(0.3, 0.24, 0.18)

var water: TideWater
var _ships: Dictionary[int, StaticBody3D] = {}
var _marks: Dictionary[int, Telegraph] = {}
var _haul_chains: Dictionary[int, ChainLine] = {}
var _hook_chains: Dictionary[Player, ChainLine] = {}


func build() -> void:
	size = Vector2(HALF * 2.0, 48.0)
	entry = Vector3(0, 0.2, 25)
	exit = Vector3(0, 0, 25)
	_beach()
	_sides()
	_dress()
	water = TideWater.on(self, Vector2(HALF * 2.0, 50.0), DATA.values["tide_low"], sand_z)
	var b := HarbourBrannoc.new()
	b.room = self
	add_boss(b, DATA, Vector3(0, sand(-7.0) + 0.1, -7), 18.0)
	seal_door(Vector3(0, 0, TOP + 0.4), HALF * 2.0)
	if Net.is_authority():
		b._on_reset()


# ---------------------------------------------------------------- places

## How high the sand is, along the way to the sea.
static func sand(z: float) -> float:
	return (clampf(z, LOW_END, TOP) - TOP) * FALL / (TOP - LOW_END)


static func sand_z(height: float) -> float:
	return TOP + height * (TOP - LOW_END) / FALL


static func on_ground(p: Vector3) -> Vector3:
	return Vector3(p.x, sand(p.z), p.z)


## Where a ship may stop: never in the deep and never against the walls.
static func on_sand(p: Vector3) -> Vector3:
	return on_ground(Vector3(clampf(p.x, -18.0, 18.0), 0, clampf(p.z, -15.0, 14.0)))


static func ship_waits_at(x: float) -> Vector3:
	return Vector3(x, -2.2, -29.0)


## Keeps your own character on the beach during the fight. Someone far away is brought in.
func hold(p: Player) -> void:
	var at := to_local(p.global_position)
	if absf(at.y) > 12.0 or absf(at.x) > HALF + BossBase.LEFT_BEHIND or at.z > TOP + BossBase.LEFT_BEHIND or at.z < BACK - 6.0:
		p.velocity = Vector3.ZERO
		p.external_velocity = Vector3.ZERO
		p.global_position = to_global(Vector3(randf_range(-2.0, 2.0), sand(17.0) + 0.3, 17.0))
		Game.announce("The fight has begun. You are brought in.", Color(0.8, 0.9, 1.0))
		return
	var inside := Vector3(clampf(at.x, -EDGE - 1.0, EDGE + 1.0), at.y, clampf(at.z, LOW_END - 1.0, TOP - 0.6))
	if inside != at:
		p.global_position = to_global(inside)


# ---------------------------------------------------------------- every machine

func _process(_delta: float) -> void:
	var b := boss as HarbourBrannoc
	if b == null or not is_instance_valid(b):
		return
	_draw_ships(b)
	_draw_hooks(b)


func _physics_process(_delta: float) -> void:
	var b := boss as HarbourBrannoc
	var me := get_tree().get_first_node_in_group(&"player") as Player
	if b == null or not is_instance_valid(b) or not b.is_engaged or b.is_dead or me == null or me.is_dead or me.flying:
		return
	# Being pulled is up to your own machine, so it never stutters.
	if me.auras.has(HarbourBrannoc.HOOKED):
		me.drift_toward(b.global_position, b.f("hook_pull_speed"), 0.5, 0.1)
	elif b.tide >= HarbourBrannoc.Tide.IN and water.contains(me.global_position):
		var at := to_local(me.global_position)
		me.drift_toward(to_global(Vector3(at.x, at.y, LOW_END)), b.f("tide_pull_speed"), 0.5, 0.1)


func _draw_ships(b: HarbourBrannoc) -> void:
	var here: Dictionary[int, bool] = {}
	for h in b.hauls:
		here[h.id] = true
		var ship := _ship(h.id)
		var at := h.at(b.f("haul_slide"))
		at.y = lerpf(h.from.y, sand(at.z), clampf(inverse_lerp(h.from.z, LOW_END + 4.0, at.z), 0.0, 1.0))
		_lay(ship, at, h.turn(), at.z > LOW_END)
		if h.t < 0.0 and not _marks.has(h.id):
			_marks[h.id] = _mark(h, b)
		if not _haul_chains.has(h.id):
			_haul_chains[h.id] = ChainLine.new(2.2)
			add_child(_haul_chains[h.id])
		_haul_chains[h.id].stretch(b.center() + b.forward() * 1.5, ship.to_global(Vector3(0, 1.2, -HULL_SIZE.z * 0.5)), 1.5 if h.t < 0.0 else 0.2, Color(1.0, 0.35, 0.12))
	for id: int in _haul_chains.keys():
		if not here.has(id):
			_haul_chains[id].queue_free()
			_haul_chains.erase(id)
			_marks.erase(id)
	for id in b.wrecks:
		here[id] = true
		var w := b.wrecks[id]
		var ship := _ship(id)
		if ship.collision_layer == 0:
			_lay(ship, Vector3(w.x, sand(w.z), w.z), w.y, true)
			ship.collision_layer = EnemyBase.LAYER_WORLD
			_step_aside(w)
	for id: int in _ships.keys():
		if not here.has(id):
			_ship_goes(_ships[id], b.gone.get(id, HarbourBrannoc.Gone.SMASHED))
			_ships.erase(id)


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
	# He wades through his own wrecks. Only you need to walk round them.
	body.add_collision_exception_with(boss)
	ArtSlot.prop(body, "strand_hull", _rough_hull.bind(body, id))
	_ships[id] = body
	return body


## Puts a hull down, tilted with the sand once it is on it.
func _lay(ship: Node3D, at: Vector3, turn: float, aground: bool) -> void:
	ship.position = at
	ship.basis = (_slope() if aground else Basis.IDENTITY) * Basis(Vector3.UP, turn)


static func _slope() -> Basis:
	return Basis(Vector3.RIGHT, -atan(FALL / (TOP - LOW_END)))


## The line a ship will take, lying on the sand.
func _mark(h: HarbourBrannoc.Haul, b: HarbourBrannoc) -> Telegraph:
	var start := h.from + h.way() * (LOW_END - h.from.z) / h.way().z
	var end := h.to + h.way() * HULL_SIZE.z * 0.5
	var t := Telegraph.new()
	t.shape = Telegraph.Shape.LINE
	t.radius = Vector2(end.x - start.x, end.z - start.z).length()
	t.width = b.f("haul_width")
	t.duration = b.f("haul_cast")
	add_child(t)
	t.position = Vector3(start.x, sand(start.z) + 0.03, start.z)
	t.basis = _slope() * Basis(Vector3.UP, h.turn())
	return t


## A hull that comes to rest on you puts you beside it.
func _step_aside(w: Vector3) -> void:
	var me := get_tree().get_first_node_in_group(&"player") as Player
	if me == null or me.flying:
		return
	var at := to_local(me.global_position)
	var q := Vector2(at.x - w.x, at.z - w.z).rotated(w.y)
	if absf(q.x) > HULL_SIZE.x * 0.5 + 0.5 or absf(q.y) > HULL_SIZE.z * 0.5 + 0.5 or absf(at.y - sand(at.z)) > 3.0:
		return
	q.x = (HULL_SIZE.x * 0.5 + 0.7) * (1.0 if q.x >= 0.0 else -1.0)
	q = q.rotated(-w.y)
	me.global_position = to_global(on_ground(Vector3(w.x + q.x, 0, w.z + q.y)) + Vector3(0, 0.2, 0))


func _ship_goes(ship: StaticBody3D, how: int) -> void:
	ship.collision_layer = 0
	var tw := ship.create_tween()
	if how == HarbourBrannoc.Gone.TAKEN:
		tw.tween_property(ship, "position", ship.position + Vector3(0, 0.5, 0), 0.8)
		tw.tween_property(ship, "position", Vector3(ship.position.x, -3.0, -31.0), 5.0).set_ease(Tween.EASE_IN)
	else:
		for along: float in [-2.2, 0.0, 2.2]:
			Fx.burst(self, ship.to_global(Vector3(0, 1.0, along)), Color(0.6, 0.45, 0.3), 2.5)
		tw.tween_property(ship, "scale", Vector3(1.25, 0.05, 1.1), 0.35)
	tw.tween_callback(ship.queue_free)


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

func _beach() -> void:
	var k := kit()
	var steps: Array[Vector2] = [Vector2(TOP + 0.2, 0), Vector2(6, 0), Vector2(LOW_END, 0), Vector2(-25, DEEP), Vector2(BACK, DEEP)]
	for i in steps.size() - 1:
		var a := steps[i]
		var b := steps[i + 1]
		var ya := a.y if a.y < 0.0 else sand(a.x)
		var yb := b.y if b.y < 0.0 else sand(b.x)
		var c: Array[Vector3] = [Vector3(-HALF, ya, a.x), Vector3(HALF, ya, a.x), Vector3(HALF, yb, b.x), Vector3(-HALF, yb, b.x)]
		k.slab(c, 1.0, SAND if i == 0 else WET_SAND, true, false)
	# Nobody walks into the deep, not even before the fight.
	Scenery.block(self, Vector3(HALF * 2.0, 8.0, 0.6), Vector3(0, -2.0, LOW_END - 1.6))


func _sides() -> void:
	var k := kit()
	for side: float in [-1.0, 1.0]:
		var x := side * (HALF + 0.4)
		var zs: Array[float] = [TOP + 0.5, 6.0, -8.0, -22.0, BACK]
		for i in zs.size() - 1:
			k.wall(Vector3(x, DEEP - 0.5, zs[i]), Vector3(x, DEEP - 0.5, zs[i + 1]), -DEEP + 0.5, 0.8, 3)
			k.rail(Vector3(x, 0, zs[i]), Vector3(x, 0, zs[i + 1]))
		k.lamp(Vector3(side * (HALF + 1.6), 0, TOP - 1.0))
		k.lamp(Vector3(side * (HALF + 1.6), 0, -4.0))
	k.commit(0.5)


## Everything here lies along the edges: the middle of the sand stays clear.
func _dress() -> void:
	var s := Sculpt.new(41)
	s.floor_dark = 0.0
	for side: float in [-1.0, 1.0]:
		for z: float in [-17.0, -9.0, -1.0]:
			s.tube([Vector3(side * 23.2, sand(z) - 0.5, z), Vector3(side * 23.0, sand(z) + 2.6, z + 0.3)], 0.32, 0.24, PLANKS, 7)
			Props.rope_coil(s, Vector3(side * 23.1, sand(z) + 1.7, z + 0.2), 0.42)
		Props.whale_ribs(s, Vector3(side * 21.2, sand(13.0) - 0.2, 13.0), 90.0 + side * 20.0, 5, 0.8)
		Props.rocks(s, Vector3(side * 22.0, sand(-12.0), -12.0), 1.3, 6)
		CourtProps.coral(s, Vector3(side * 22.6, sand(3.0), 3.0), 1.4, Color(0.55, 0.28, 0.3))
	# The weed line: how far up the sea takes things.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 420:
		var x := rng.randf_range(-HALF + 0.6, HALF - 0.6)
		var z := WEED_LINE + sin(x * 0.35) * 0.6 + rng.randfn(0.0, 0.45)
		s.box(Vector3(rng.randf_range(0.15, 0.6), 0.05, rng.randf_range(0.08, 0.25)), Vector3(x, sand(z) + 0.02, z), s.vary(Color(0.12, 0.15, 0.08), 0.3), Vector3(0, rng.randf_range(-70, 70), 0))
	s.commit(self, 0.5)


func _rough_hull(body: Node3D, id: int) -> void:
	var s := Sculpt.new(id % 7 + 60)
	s.floor_dark = 0.0
	CourtProps.round_boat(s, Vector3(0, 0.9, 0), 0.0, HULL_SIZE.z, Color(0, 0, 0, 0), true, Vector2(3, 58))
	Props.barrel(s, Vector3(1.0, 0, 1.4), 0.9)
	Props.crate(s, Vector3(0.9, 0, -1.0), 0.8, 20)
	CourtProps.barnacles(s, Vector3(-0.9, 1.2, 0), 1.2, 24, Vector3(-1, 0.3, 0))
	s.commit(body, 0.4)
