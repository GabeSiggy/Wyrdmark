class_name BossRoom
extends Node3D
## One boss room of the Salt Court, with its floor, walls and boss, built around its own middle so a
## level can put it anywhere and turn it (specs/salt-court/new-bosses.md). The floor you fight on is at
## y = 0, and the party comes in from +Z unless the room says otherwise.
##   var room := SenanRoom.new(); room.position = ...; add_child(room); room.build()

var boss: BossBase
## Where the party arrives and leaves, seen from the room's middle.
var entry: Vector3 = Vector3(0, 0, 10)
var exit: Vector3 = Vector3(0, 0, 10)
var size: Vector2 = Vector2(40, 40)
var _kit: LayoutKit


func build() -> void:
	pass


## The rough building blocks, on this room's own floor.
func kit() -> LayoutKit:
	if _kit == null:
		_kit = LayoutKit.new(self)
	return _kit


## A place for a finished prop (see ArtSlot), or the rough one until it is there.
func slot(id: String, at: Vector3, turn: float, stand_in: Callable) -> void:
	var spot := Node3D.new()
	spot.position = at
	spot.rotation_degrees.y = turn
	add_child(spot)
	ArtSlot.prop(spot, id, stand_in)


## Puts the boss in the level at `at` (seen from the room), looking at the entry.
func add_boss(b: BossBase, data: BossData, at: Vector3, radius: float) -> void:
	boss = b
	b.setup(data)
	b.position = at
	add_child(b)
	b.spawn_position = b.global_position
	b.arena_center = global_position
	b.arena_radius = radius
	b.face_toward(to_global(entry))


## The doorway to seal: `at` seen from the room, `turn` in degrees on top of the room's own.
func seal_door(at: Vector3, width: float, turn: float = 0.0) -> void:
	boss.door_centers.append(to_global(at))
	boss.door_widths.append(width)
	boss.door_turns.append(rad_to_deg(global_rotation.y) + turn)


## Is this place inside the room's outline?
func holds(place: Vector3) -> bool:
	var at := to_local(place)
	return absf(at.x) <= size.x * 0.5 and absf(at.z) <= size.y * 0.5 and at.y > -8.0 and at.y < 14.0
