extends Node
## Checks that enemies find their way round corners and up stairs (dungeon spec D57).
##   godot --headless --path . -- --autotest=paths

const AT := Vector3(300, 0, 300)

var failures: int = 0
var room: Node3D


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func _ready() -> void:
	go.call_deferred()


func _block(size: Vector3, at: Vector3, tilt: float = 0.0) -> void:
	Scenery.block(room, size, at).rotation.x = deg_to_rad(tilt)


## A floor with a U-shaped wall that opens away from the player, and a balcony up a ramp.
func _build() -> void:
	room = Node3D.new()
	get_tree().current_scene.add_child(room)
	room.position = AT
	_block(Vector3(40, 1, 40), Vector3(0, -0.5, 0))
	_block(Vector3(10, 4, 1), Vector3(-8, 2, 0))
	_block(Vector3(1, 4, 8), Vector3(-13, 2, -4))
	_block(Vector3(1, 4, 8), Vector3(-3, 2, -4))
	_block(Vector3(6, 0.5, 10), Vector3(14, 4.75, 12))
	_block(Vector3(3, 0.5, 14.0), Vector3(14, 2.35, 0.6), -21.0)


## Seconds until the enemy is close enough to hit the player, or -1.
func _chase(from: Vector3, to: Vector3, limit: float) -> float:
	var p := get_tree().get_first_node_in_group(&"player") as Player
	p.global_position = AT + to
	p.velocity = Vector3.ZERO
	var e := Enemy.from_data(load("res://data/enemies/ebbwalker_raider.tres") as EnemyData)
	room.add_child(e)
	e.global_position = AT + from
	e.spawn_position = e.global_position
	await get_tree().physics_frame
	e.engage()
	var t := 0.0
	var found := -1.0
	while t < limit:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		p.health = p.max_health
		p.global_position = AT + to
		if e.global_position.distance_to(p.global_position) <= e.data.attack_range:
			found = t
			break
	if found < 0.0:
		print("       it stopped at %s" % (e.global_position - AT))
		if WalkMap.of(e) != null:
			print("       way: ", WalkMap.of(e).path(AT + from, AT + to))
	e.queue_free()
	await get_tree().physics_frame
	return found


func go() -> void:
	await get_tree().create_timer(0.5).timeout
	_build()
	await get_tree().physics_frame
	var wall := [Vector3(-8, 0.2, -2.5), Vector3(-8, 0.2, 8)]
	var stairs := [Vector3(14, 0.2, -14), Vector3(14, 5.1, 14)]
	var below := [Vector3(10, 0.2, 14), Vector3(14, 5.1, 14)]
	check(await _chase(wall[0], wall[1], 6.0) < 0.0, "without a walk map the wall stops it, so this room is a real test")
	WalkMap.make(room)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var a: float = await _chase(wall[0], wall[1], 14.0)
	check(a > 0.0, "it walks out of the U and round the wall (%.1fs)" % a)
	var b: float = await _chase(stairs[0], stairs[1], 14.0)
	check(b > 0.0, "it walks up the ramp to the balcony (%.1fs)" % b)
	var c: float = await _chase(below[0], below[1], 20.0)
	check(c > 0.0, "from under the balcony it goes back to the ramp and up (%.1fs)" % c)
	get_tree().quit(1 if failures > 0 else 0)
