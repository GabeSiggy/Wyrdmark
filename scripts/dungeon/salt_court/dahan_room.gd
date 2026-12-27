class_name DahanRoom
extends BossRoom
## Four flat roofs over the drowned city, two planks between each and the next, and the sea 5 m below
## (specs/salt-court/new-bosses.md). Everything here moves on every player's machine from what Dahan says.
## Falling in is handled for your own character, on your own machine. Stand-in shapes until the real art.

## The middle of each roof, in the order he takes them.
const DECKS: Array[Vector3] = [Vector3(14, 0, 11), Vector3(14, 0, -11), Vector3(-14, 0, -11), Vector3(-14, 0, 11)]
const DECK := Vector2(20, 14)
const SEA := -5.0
## Where a sunken roof comes to rest.
const SUNK := -8.5
## Planks lie this far either side of the middle.
const PLANK_AT := 4.5
const PLANK_WIDE := 2.4
## A sinking roof creaks lower for most of its time, then drops.
const CREAK := 0.7
const PLUNGE := 2.5
const DATA := preload("res://data/dungeons/salt_court/bosses/dahan.tres")
const SLATE := Color(0.3, 0.33, 0.38)
const FOAM := Color(0.75, 0.95, 1.0)

## Where the raft floats beside each roof, and the corners it passes on its way.
const RAFT_WAY: Array[Vector2] = [Vector2(28, 11), Vector2(28, -11), Vector2(16, -22), Vector2(-16, -22), Vector2(-28, -11), Vector2(-28, 11)]
const RAFT_STOP: Array[int] = [0, 1, 4, 5]

## False until the sea is in: before that there are streets below, and Dahan isn't there yet.
var sea_is_in: bool = true:
	set(on):
		sea_is_in = on
		if boss != null and not boss.is_dead:
			boss.visible = on
			boss.collision_layer = EnemyBase.LAYER_ENEMY if on else 0
			boss.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
		if _raft != null:
			_raft.visible = on

var _decks: Array[AnimatableBody3D] = []
## Loose slates along the rim of each roof: they lift before it goes. null = this roof's art has none.
var _slates: Array[Node3D] = []
var _planks: Dictionary[Vector2i, StaticBody3D] = {}
var _raft: Node3D
## The finished Raftman, once there is one. He can throw.
var _man: ArtModel = null
var _coils: Array[Node3D] = []
var _raft_at: float = 0.0
var _pile: Node3D
var _foam: Node3D


## The Raftman helps only if the party saved him during the flood.
func raftman_is_here() -> bool:
	return Game.get_meta(&"raftman_saved", false)


func build() -> void:
	size = Vector2(60, 48)
	entry = Vector3(10, 0.2, 17)
	exit = Vector3(-23.5, 0, 11)
	for i in DECKS.size():
		_roof(i)
	for i in DECKS.size() - 1:
		for side in 2:
			_plank(Vector2i(i, side))
	_swell_marks()
	if raftman_is_here():
		_raftman()
	var level := Net._level_of(self)
	var d := Dahan.new()
	d.setup(DATA)
	d.room = self
	d.position = to_global(DECKS[0] + Vector3(0, 0.1, -3))
	d.rotation.y = global_rotation.y + PI
	level.add_child(d)
	d.arena_center = to_global(DECKS[0])
	d.arena_radius = 8.0
	boss = d


# ---------------------------------------------------------------- places

## Which roof this spot is over, or -1.
func deck_at(at: Vector3) -> int:
	var p := to_local(at)
	for i in DECKS.size():
		if absf(p.x - DECKS[i].x) <= DECK.x * 0.5 + 0.3 and absf(p.z - DECKS[i].z) <= DECK.y * 0.5 + 0.3:
			return i
	return -1


## The nearest spot on a roof, `margin` in from its edge.
func keep_on(i: int, at: Vector3, margin: float) -> Vector3:
	var p := to_local(at)
	p.x = clampf(p.x, DECKS[i].x - DECK.x * 0.5 + margin, DECKS[i].x + DECK.x * 0.5 - margin)
	p.z = clampf(p.z, DECKS[i].z - DECK.y * 0.5 + margin, DECKS[i].z + DECK.y * 0.5 - margin)
	p.y = maxf(p.y, 0.0)
	return to_global(p)


## Where he comes down: close to the planks, so nobody has to run far to reach him.
func landing(i: int) -> Vector3:
	return keep_on(i, to_global(DECKS[i - 1]), 3.5)


func _plank_ends(id: Vector2i) -> Array[Vector3]:
	var way := (DECKS[id.x + 1] - DECKS[id.x]).normalized()
	var side := way.cross(Vector3.UP) * (PLANK_AT if id.y == 0 else -PLANK_AT)
	var middle := (DECKS[id.x] + DECKS[id.x + 1]) * 0.5 + side
	return [middle - way * 4.6, middle + way * 4.6]


func plank_middle(id: Vector2i) -> Vector3:
	var ends := _plank_ends(id)
	return to_global((ends[0] + ends[1]) * 0.5)


func _stands(i: int) -> bool:
	return is_inf((boss as Dahan).sinks_in[i])


## Back up out of the water: the nearest roof that isn't going under. In the fight, never one ahead of him.
func dry_spot(at: Vector3) -> Vector3:
	if boss.is_engaged:
		return keep_on((boss as Dahan).deck, at, 1.5) + Vector3(0, 0.3, 0)
	var best := Vector3.INF
	for i in DECKS.size():
		if _stands(i):
			var spot := keep_on(i, at, 1.5)
			if best == Vector3.INF or spot.distance_to(at) < best.distance_to(at):
				best = spot
	return best + Vector3(0, 0.3, 0)


# ---------------------------------------------------------------- falling in (your own character)

func _physics_process(delta: float) -> void:
	if boss == null:
		return
	_move_roofs()
	var me := Net.local_player()
	if me == null or not sea_is_in:
		return
	var p := to_local(me.global_position)
	if p.y < SEA + 0.2 and p.y > SEA - 5.0 and absf(p.x) < size.x * 0.5 and absf(p.z) < size.y * 0.5:
		fall_in(me)


func fall_in(me: Player) -> void:
	var fight := boss as Dahan
	Fx.spray(Net._level_of(self), me.global_position + Vector3(0, 0.5, 0), FOAM, 40, 8.0)
	var back := dry_spot(me.global_position)
	me.cancel_pull()
	me.external_velocity = Vector3.ZERO
	me.velocity = Vector3.ZERO
	me.dash(Vector3.FORWARD, 0.01, 0.05)
	if not me.is_dead:
		me.apply_soaked(15.0)
		var fighting := fight.is_engaged and not fight.is_dead
		if fighting:
			me.lose_health(me.max_health * fight.f("fall_share"), "The sea")
		else:
			me.lose_health(minf(me.max_health * fight.f("calm_fall_share"), me.health - 1.0), "The sea")
		if me.is_dead and fight.ropes > 0:
			me.auras.apply(Party.ROPE_COMING, INF)
	me.global_position = back


# ---------------------------------------------------------------- roofs and planks

func _roof(i: int) -> void:
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.collision_layer = EnemyBase.LAYER_WORLD
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(DECK.x, 1.0, DECK.y)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	add_child(body)
	body.position = DECKS[i]
	ArtSlot.prop(body, "roof_deck", _rough_roof.bind(i, body))
	_slates.append(body.find_child("loose_slates", true, false) as Node3D)
	_decks.append(body)


func _rough_roof(i: int, body: Node3D) -> void:
	var s := Sculpt.new(40 + i)
	s.floor_dark = 0.0
	s.sheet(Rect2(-DECK * 0.5, DECK), 0.0, Sculpt.Stuff.SHINGLES, SLATE)
	s.box(Vector3(DECK.x, 0.9, DECK.y), Vector3(0, -0.5, 0), Color(0.24, 0.19, 0.14))
	s.box(Vector3(DECK.x - 1.6, 8.0, DECK.y - 1.6), Vector3(0, -4.9, 0), Color(0.4, 0.4, 0.38))
	s.commit(body, 0.4)
	var loose := Node3D.new()
	loose.name = "loose_slates"
	body.add_child(loose)
	var l := Sculpt.new(50 + i)
	for k in 34:
		var t := k / 34.0 * 4.0
		var along := fmod(t, 1.0) * 2.0 - 1.0
		var spot := Vector3(along * DECK.x * 0.48, 0.03, DECK.y * 0.47) if int(t) % 2 == 0 else Vector3(DECK.x * 0.48, 0.03, along * DECK.y * 0.47)
		if int(t) >= 2:
			spot = -spot + Vector3(0, 0.06, 0)
		l.box(Vector3(0.9, 0.05, 0.6), spot, l.vary(SLATE, 0.2), Vector3(l.rng.randf_range(-4, 4), l.rng.randf_range(-30, 30), 0))
	l.commit(loose, 0.4)


func _plank(id: Vector2i) -> void:
	var ends := _plank_ends(id)
	var body := Scenery.block(self, Vector3(PLANK_WIDE, 0.2, ends[0].distance_to(ends[1])), (ends[0] + ends[1]) * 0.5 - Vector3(0, 0.08, 0),
		rad_to_deg(atan2(ends[1].x - ends[0].x, ends[1].z - ends[0].z)))
	ArtSlot.prop(body, "plank", func() -> void:
		var s := Sculpt.new(60 + id.x * 2 + id.y)
		for k in 3:
			s.box(Vector3(PLANK_WIDE / 3.0 - 0.05, 0.14, ends[0].distance_to(ends[1])), Vector3((k - 1) * PLANK_WIDE / 3.0, 0.03, 0), s.vary(Props.WOOD, 0.2))
		s.commit(body, 0.3))
	_planks[id] = body


func _move_roofs() -> void:
	var fight := boss as Dahan
	for i in _decks.size():
		var y := 0.0
		var left := fight.sinks_in[i]
		if not is_inf(left):
			y = -CREAK * clampf(1.0 - (left - PLUNGE) / 12.0, 0.0, 1.0) if left > PLUNGE else lerpf(SUNK, -CREAK, left / PLUNGE)
			y += sin(Game.time * 31.0) * 0.015 if left > 0.0 else 0.0
		_decks[i].position.y = y
		if _slates[i] != null:
			_slates[i].position.y = 0.0 if is_inf(left) or left <= 0.0 else 0.14 + 0.1 * absf(sin(Game.time * 9.0))
	for id in _planks:
		var gone := fight.cut_planks.has(id) or fight.sinks_in[id.x] <= PLUNGE
		_planks[id].collision_layer = 0 if gone else EnemyBase.LAYER_WORLD
		_planks[id].position.y = move_toward(_planks[id].position.y, SUNK if gone else -0.08, 0.12)
		_planks[id].rotation.z = sin(Game.time * 40.0) * 0.05 if fight.chopping == id else 0.0


# ---------------------------------------------------------------- the swell's warning

## Built facing -Z: the water piles up at +Z and runs towards -Z.
func _swell_marks() -> void:
	_foam = Node3D.new()
	add_child(_foam)
	var g := Sculpt.new(70)
	g.layer = Sculpt.Layer.GLOW
	for x in range(-4, 5):
		for z in range(-2, 3):
			g.begin(Vector3(x * 2.2, 0.07, z * 3.0))
			g.box(Vector3(0.16, 0.03, 1.7), Vector3(0, 0, 0), FOAM)
			g.box(Vector3(0.14, 0.03, 0.8), Vector3(-0.25, 0, -0.6), FOAM, Vector3(0, -40, 0))
			g.box(Vector3(0.14, 0.03, 0.8), Vector3(0.25, 0, -0.6), FOAM, Vector3(0, 40, 0))
			g.end()
	g.commit(_foam, 0.0, 0.9, false)
	_pile = Node3D.new()
	_foam.add_child(_pile)
	var water := MeshInstance3D.new()
	var hump := CylinderMesh.new()
	hump.top_radius = 2.4
	hump.bottom_radius = 2.4
	hump.height = 21.0
	water.mesh = hump
	water.rotation_degrees.z = 90
	water.material_override = CharacterModel.see_through(Color(0.25, 0.6, 0.7), 0.6, 0.4)
	_pile.add_child(water)
	_foam.visible = false


func _process(delta: float) -> void:
	if boss == null:
		return
	var fight := boss as Dahan
	_foam.visible = fight.swell_left > 0.0 and fight.swell_way != Vector3.ZERO
	if _foam.visible:
		var way := fight.swell_way
		var sideways := way.x != 0.0
		var share := 1.0 - fight.swell_left / fight.f("swell_warning")
		_foam.position = DECKS[fight.deck]
		_foam.rotation.y = atan2(-way.x, -way.z)
		# The marks are made for the short way across a roof. The long way needs them turned to fit.
		_foam.scale = Vector3(DECK.y / DECK.x, 1, DECK.x / DECK.y) if sideways else Vector3.ONE
		_pile.position = Vector3(0, lerpf(-4.0, 0.4, share), DECK.y * 0.5 + 2.4)
	if _raft != null:
		_sail(delta)


# ---------------------------------------------------------------- the Raftman

func _raftman() -> void:
	_raft = Node3D.new()
	add_child(_raft)
	ArtSlot.prop(_raft, "raft", _rough_raft)
	# A finished raft shows its ropes the same way, if it has coils with these names.
	for k in 3:
		var coil := _raft.find_child("rope_%d" % (k + 1), true, false) as Node3D
		if coil != null:
			_coils.append(coil)
	Scenery.lamp(_raft, Vector3(1.4, 3.0, -1.8), GOLD, 3.0, 12.0)
	_man = ArtSlot.person("raftman", Color(0.45, 0.33, 0.2))
	var man: Node3D = _man
	if man == null:
		man = TraderFigure.new().build(Color(0.45, 0.33, 0.2), Color(0.6, 0.58, 0.52))
	man.position = Vector3(0, 0.3, 0)
	_raft.add_child(man)
	Greybox.label(_raft, "The Raftman", Vector3(0, 2.7, 0), 44)


func _rough_raft() -> void:
	var s := Sculpt.new(80)
	for k in 6:
		s.box(Vector3(0.62, 0.35, 5.0), Vector3(-1.65 + k * 0.66, 0.1, 0), s.vary(Props.WOOD, 0.2))
	s.tube([Vector3(0, 0.2, 1.8), Vector3(0, 5.4, 1.8)], 0.12, 0.08, Props.DARK_WOOD, 6)
	Props.lantern_post(s, Vector3(1.4, 0.2, -1.8))
	s.commit(_raft, 0.4)
	for k in 3:
		var coil := Node3D.new()
		coil.name = "rope_%d" % (k + 1)
		coil.position = Vector3(0, 1.4 + k * 1.1, 1.6)
		coil.rotation_degrees.x = 90
		_raft.add_child(coil)
		var r := Sculpt.new(81)
		Props.rope_coil(r, Vector3.ZERO, 0.55)
		r.commit(coil)


const GOLD := Color(1.0, 0.75, 0.4)


func _sail(delta: float) -> void:
	var fight := boss as Dahan
	_raft_at = move_toward(_raft_at, RAFT_STOP[fight.deck], delta * 0.4)
	var i := mini(int(_raft_at), RAFT_WAY.size() - 2)
	var at := RAFT_WAY[i].lerp(RAFT_WAY[i + 1], _raft_at - i)
	_raft.position = Vector3(at.x, SEA + 0.1 + sin(Game.time * 1.1) * 0.12, at.y)
	_raft.rotation.y = lerp_angle(_raft.rotation.y, atan2(at.x, at.y), delta * 2.0)
	var shown := fight.ropes if fight.is_engaged else int(fight.f("ropes"))
	for k in _coils.size():
		_coils[k].visible = k < shown


func throw_rope(to: Vector3) -> void:
	if _raft != null:
		if _man != null:
			_man.play_tell(&"throw", {"clip": "throw"})
		Fx.streak(Net._level_of(self), _raft.global_position + Vector3(0, 1.8, 0), to, Color(0.85, 0.7, 0.45), 0.12, 1.6)
