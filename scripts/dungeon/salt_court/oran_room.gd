class_name OranRoom
extends BossRoom
## The toll yard: a round yard with nothing in it but people, under scales as high as a house
## (specs/salt-court/new-bosses.md, "Sizes"). Stand-in shapes until the real art comes.

const DATA := preload("res://data/dungeons/salt_court/bosses/oran.tres")
const TOWNSFOLK := preload("res://data/enemies/townsfolk.tres")
const YARD := 24.0
## How far from the middle people fight and walk.
const FIGHT := 18.0
const BEAM_Y := 15.0
const ARM := 12.0
const PAN_Y := 5.0
## How far one weight pulls the pan down, and the lowest it goes.
const PAN_DROP := 0.4
const PAN_LOWEST := 0.9
const BRONZE := Color(0.32, 0.42, 0.36)
const GOLD := Color(1.0, 0.7, 0.25)

## Collectors' paths, seen from the room: from the edge of the yard to a pan.
var paths: Array[Array] = [
	[Vector3(-20, 0, 8), Vector3(ARM, 0, -17)],
	[Vector3(20, 0, 8), Vector3(-ARM, 0, -17)],
	[Vector3(-20, 0, -2), Vector3(ARM, 0, -17)],
]
## Where the toll is paid.
var plate := Vector3(0, 0, 9)

var _beam: Node3D
var _pans: Array[Node3D] = []
var _path_marks: Array[Node3D] = []
var _plate_glow: Node3D
var _plate_label: Label3D
var _drop: float = 0.0


func build() -> void:
	size = Vector2(YARD * 2.0, YARD * 2.0)
	entry = Vector3(0, 0.2, YARD - 2.0)
	exit = Vector3(0, 0, YARD - 2.0)
	_floor()
	_scales()
	_plate()
	for p in paths:
		_path(p[0], p[1])
	var level := Net._level_of(self)
	var oran := Oran.new()
	oran.setup(DATA)
	oran.room = self
	oran.position = to_global(Vector3(0, 0.1, -6))
	oran.rotation.y = global_rotation.y + PI
	level.add_child(oran)
	oran.arena_center = global_position
	oran.arena_radius = YARD
	oran.set(&"ring_seal", YARD - 0.5)
	boss = oran
	var count := int(DATA.v("townsfolk", Game.party_size))
	for i in count:
		var t := Enemy.from_data(TOWNSFOLK) as Townsfolk
		t.look = i
		var a := TAU * i / count + 0.4
		t.position = to_global(Vector3(cos(a), 0, sin(a)) * (FIGHT if i % 2 == 0 else FIGHT * 0.6) + Vector3(0, 0.1, 0))
		t.home = global_position
		t.home_radius = FIGHT
		level.add_child(t)
		oran.watch(t)


func _floor() -> void:
	Scenery.block_round(self, YARD, 1.0, Vector3(0, -1.0, 0))
	var s := Sculpt.new(21)
	s.floor_dark = 0.0
	Props.flagstones(s, Rect2(-YARD, -YARD, YARD * 2, YARD * 2), 0.0, Color(0.42, 0.44, 0.45), func(x: float, z: float) -> bool: return x * x + z * z < FIGHT * FIGHT)
	Props.cobbles(s, Rect2(-YARD, -YARD, YARD * 2, YARD * 2), 0.0, Color(0.36, 0.37, 0.39), func(x: float, z: float) -> bool:
		var d := x * x + z * z
		return d >= FIGHT * FIGHT and d < YARD * YARD)
	s.commit(self, 0.35)


func _scales() -> void:
	var s := Sculpt.new(22)
	s.lathe([Vector2(2.4, 0), Vector2(2.2, 0.8), Vector2(1.2, 1.4), Vector2(0.8, 4.0), Vector2(0.65, 13.0), Vector2(1.1, 14.4), Vector2(0.5, 16.0), Vector2(0.0, 16.6)], Vector3(0, 0, -21), BRONZE, 14)
	s.commit(self, 0.3)
	Scenery.block_round(self, 2.2, 16.0, Vector3(0, 0, -21))
	_beam = Node3D.new()
	_beam.position = Vector3(0, BEAM_Y, -21)
	add_child(_beam)
	var b := Sculpt.new(23)
	b.box(Vector3(ARM * 2.0 + 2.0, 0.7, 0.6), Vector3.ZERO, BRONZE)
	b.box(Vector3(1.6, 1.6, 0.9), Vector3.ZERO, BRONZE.lightened(0.1))
	b.commit(_beam, 0.3)
	for side: float in [-1.0, 1.0]:
		var pan := Node3D.new()
		pan.position = Vector3(side * ARM, PAN_Y, -21)
		add_child(pan)
		var p := Sculpt.new(24)
		p.lathe([Vector2(0.4, -0.7), Vector2(1.8, -0.45), Vector2(2.7, 0.0), Vector2(2.9, 0.2), Vector2(2.6, 0.2), Vector2(1.6, -0.25), Vector2(0.0, -0.4)], Vector3.ZERO, BRONZE, 18)
		for k in 3:
			var a := TAU * k / 3.0
			Props.chain(p, Vector3(cos(a) * 2.7, 0.2, sin(a) * 2.7), Vector3(0, BEAM_Y - PAN_Y, 0))
		p.commit(pan, 0.3)
		_pans.append(pan)
	for side: float in [-1.0, 1.0]:
		Scenery.lamp(self, Vector3(side * 6.0, 7.0, -17), GOLD, 4.0, 20.0)
	Greybox.label(self, "THE SCALES", Vector3(0, 17.6, -21), 90, GOLD)


func _plate() -> void:
	var s := Sculpt.new(25)
	s.cyl(1.8, 1.7, 0.06, plate, Color(0.3, 0.27, 0.2), 20)
	s.commit(self, 0.3)
	_plate_glow = Node3D.new()
	_plate_glow.position = plate
	add_child(_plate_glow)
	var g := Sculpt.new(26)
	g.layer = Sculpt.Layer.GLOW
	g.cyl(1.7, 1.7, 0.05, Vector3(0, 0.05, 0), GOLD, 20)
	g.commit(_plate_glow, 0.0, 1.6, false)
	Scenery.lamp(_plate_glow, Vector3(0, 2.0, 0), GOLD, 3.0, 9.0)
	_plate_label = Greybox.label(_plate_glow, "", Vector3(0, 2.6, 0), 80, GOLD)
	_plate_glow.visible = false


func _path(a: Vector3, b: Vector3) -> void:
	var mark := Node3D.new()
	add_child(mark)
	var g := Sculpt.new(27)
	g.layer = Sculpt.Layer.GLOW
	var way := (b - a).normalized()
	var turn := rad_to_deg(atan2(-way.x, -way.z))
	var at := 0.0
	while at < a.distance_to(b):
		g.begin(a + way * at + Vector3(0, 0.04, 0), turn)
		g.tri(Vector3(-0.45, 0, 0.35), Vector3(0.45, 0, 0.35), Vector3(0, 0, -0.45), GOLD)
		g.tri(Vector3(0.45, 0, 0.35), Vector3(-0.45, 0, 0.35), Vector3(0, 0, -0.45), GOLD)
		g.end()
		at += 1.8
	g.commit(mark, 0.0, 1.5, false)
	mark.visible = false
	_path_marks.append(mark)


func _process(delta: float) -> void:
	if boss == null:
		return
	var oran := boss as Oran
	for i in _path_marks.size():
		_path_marks[i].visible = oran.walks.has(i)
	_plate_glow.visible = oran.toll_left > 0.0
	_plate_label.text = "A QUARTER OF YOUR HEALTH\n%d" % ceili(oran.toll_left)
	_drop = move_toward(_drop, minf(oran.weights * PAN_DROP, PAN_Y - PAN_LOWEST), delta * 1.5)
	_pans[0].position.y = PAN_Y - _drop
	_pans[1].position.y = PAN_Y + _drop
	_beam.rotation.z = asin(_drop / ARM)
