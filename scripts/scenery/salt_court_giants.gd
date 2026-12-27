class_name SaltCourtGiants
extends RefCounted
## The colossal things that make the drowned city feel overwhelming (salt-court layout LY5): the sea
## arches round it, the two kings at the market gate, the crown round the king's well, the bell tower's
## belfry and the wreck over the harbour. You never climb them. Each has an art slot (art-slots.md).

const STREET := -14.0
## Where the piers of the sea arches stand (degrees round the city). None in front of the beach (90).
const PIERS: Array[float] = [124.0, 141.0, 158.0, 175.0, 192.0, 209.0, 226.0, 243.0, 260.0, 277.0, 294.0, 311.0, 328.0, 345.0, 362.0, 379.0, 396.0, 413.0]
const PIER_RING := 178.0
const PIER_HIGH := 72.0
const ARCH_FOOT := 30.0
const KING_HIGH := 44.0
const CROWN: Array[float] = [35.0, 55.0, 125.0, 145.0, 215.0, 235.0, 305.0, 325.0]
const BELL := Vector3(38, 0, -80)

var kit: LayoutKit


func build(p_kit: LayoutKit) -> void:
	kit = p_kit
	_sea_arches()
	for side: float in [-1.0, 1.0]:
		# Hooded kings with their backs to the sea wall, looking down over the market into the city.
		_giant("colossus", Vector3(side * 30.0, STREET, 143.0), 180.0 + side * 16.0, func(at: Node3D) -> void:
			_made(at, func(s: Sculpt) -> void: Props.statue(s, Vector3.ZERO, 180.0, KING_HIGH, LayoutKit.STONE.lightened(0.04))))
		Scenery.block_round(kit.root, 5.5, KING_HIGH, Vector3(side * 30.0, STREET, 143.0))
	for a in CROWN:
		var at := LayoutKit.on_ring(Vector3.ZERO, 27.6, a, STREET)
		var broken := int(a) % 3 == 1
		_giant("crown_pillar_broken" if broken else "crown_pillar", at, -a, func(n: Node3D) -> void:
			_made(n, func(s: Sculpt) -> void: Props.pillar(s, Vector3.ZERO, 17.0 if broken else 34.0, 1.5, LayoutKit.STONE, Color(0, 0, 0, 0), broken)))
		Scenery.block_round(kit.root, 1.6, 17.0 if broken else 34.0, at)
	_giant("belfry", BELL + Vector3(0, STREET, 0), 0.0, func(n: Node3D) -> void: _made(n, _belfry))
	for a: float in [45.0, 135.0, 225.0, 315.0]:
		Scenery.block_round(kit.root, 1.5, 44.0, LayoutKit.on_ring(BELL, 11.4, a, STREET))
	_giant("harbour_wreck", LayoutKit.on_ring(Vector3.ZERO, 150.0, 187.0, STREET), 83.0, func(n: Node3D) -> void:
		_made(n, func(s: Sculpt) -> void: CourtProps.round_boat(s, Vector3(0, 3.0, 0), 0.0, 34.0, Color(0, 0, 0, 0), true, Vector2(8, 24))))


## A finished file for this slot, or the rough shape.
func _giant(id: String, at: Vector3, turn: float, rough: Callable) -> void:
	var place := Node3D.new()
	kit.root.add_child(place)
	place.position = at
	place.rotation_degrees.y = turn
	ArtSlot.prop(place, id, rough.bind(place))


static func _made(parent: Node3D, shape: Callable) -> void:
	var s := Sculpt.new(77)
	s.floor_dark = 0.0
	shape.call(s)
	s.commit(parent, 0.2)


## Piers as thick as houses, standing in the open sea, and the arches between them. The sea shows below.
func _sea_arches() -> void:
	for i in PIERS.size():
		var at := LayoutKit.on_ring(Vector3.ZERO, PIER_RING, PIERS[i], -2.0)
		var broken := i in [4, 9]
		_giant("sea_pier_broken" if broken else "sea_pier", at, -PIERS[i], func(n: Node3D) -> void:
			_made(n, func(s: Sculpt) -> void: CourtProps.round_tower(s, Vector3.ZERO, PIER_HIGH * (0.62 if broken else 1.0), 6.0, LayoutKit.LAMP, Vector2.ZERO, broken)))
		if i == 0 or broken or i - 1 in [4, 9]:
			continue
		var from := LayoutKit.on_ring(Vector3.ZERO, PIER_RING, PIERS[i - 1], ARCH_FOOT)
		var to := LayoutKit.on_ring(Vector3.ZERO, PIER_RING, PIERS[i], ARCH_FOOT)
		var way := to - from
		_giant("sea_arch", (from + to) * 0.5, rad_to_deg(atan2(-way.z, way.x)), func(n: Node3D) -> void:
			_made(n, _great_arch.bind(way.length() - 10.0)))


## `gap` metres between its feet, with a parapet on top.
static func _great_arch(s: Sculpt, gap: float) -> void:
	var r := gap * 0.5
	var high := r * 0.62
	var n := 15
	for i in n:
		var a := PI * (i + 0.5) / n
		var next := Vector2(cos(a) * r, sin(a) * high)
		var slant := atan2(cos(a) * high, -sin(a) * r)
		s.box(Vector3(PI * r / n * 0.98, 3.2, 5.0), Vector3(next.x, next.y, 0), s.vary(LayoutKit.STONE, 0.1), Vector3(0, 0, rad_to_deg(slant)))
	for side: float in [-1.0, 1.0]:
		s.box(Vector3(gap + 4.0, 1.4, 0.8), Vector3(0, high + 3.4, side * 2.3), LayoutKit.STONE.lightened(0.05))
	s.box(Vector3(gap + 4.0, 2.4, 4.2), Vector3(0, high + 2.0, 0), LayoutKit.STONE.darkened(0.05))
	for i in 3:
		Props.hanging(s, Vector3((i - 1) * gap * 0.25, high - 1.6, 2.4), 6.0, 9, 3.0, LayoutKit.WEED)


## Four legs round the climbing tower, a crown on them, and a spire: 66 metres from the street.
static func _belfry(s: Sculpt) -> void:
	for a: float in [45.0, 135.0, 225.0, 315.0]:
		var foot := LayoutKit.on_ring(Vector3.ZERO, 11.4, a, 0.0)
		Props.pillar(s, foot, 42.0, 1.4, LayoutKit.STONE)
		var next := LayoutKit.on_ring(Vector3.ZERO, 11.4, a + 90.0, 0.0)
		var top := Vector3(0, 41.0, 0)
		s.tube([foot + top, (foot + next) * 0.5 + top + Vector3(0, 5.0, 0), next + top], 1.0, 1.0, LayoutKit.STONE, 8)
		s.tube([foot + top, foot * 0.55 + Vector3(0, 50.0, 0), Vector3(0, 53.0, 0)], 0.9, 0.7, LayoutKit.STONE, 8)
	s.lathe([Vector2(4.6, 0), Vector2(5.2, 0.8), Vector2(3.0, 5.0), Vector2(0.0, 15.0)], Vector3(0, 51.0, 0), LayoutKit.STONE.darkened(0.2), 12)
	s.layer = Sculpt.Layer.GLOW
	s.ball(Vector3.ONE * 1.3, Vector3(0, 48.0, 0), LayoutKit.LAMP, 0.0, 2)
	s.layer = Sculpt.Layer.SOLID
