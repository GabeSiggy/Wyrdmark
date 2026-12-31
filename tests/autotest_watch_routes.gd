extends Node
## Check the real trial's closed streets, with no help from drains or roofs.
## godot --headless --fixed-fps 60 res://prototypes/street_watch/watch.tscn -- --autotest=watch_routes --start=shingle
const Lanes = preload("res://prototypes/street_watch/lanes.gd")
const Districts = preload("res://prototypes/street_watch/districts.gd")
const START := Vector2i(0, 44)
const Y := -14.0
var space: PhysicsDirectSpaceState3D
var query := PhysicsShapeQueryParameters3D.new()
var capsule := CapsuleShape3D.new()
var bad := 0


func _ready() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var city := get_tree().current_scene
	if city == null or not city.get("tide_lock"):
		printerr("FAIL launch watch.tscn")
		get_tree().quit(2)
		return
	space = city.get_world_3d().direct_space_state
	query.collision_mask = EnemyBase.LAYER_WORLD
	query.shape = capsule
	check(not city.tide_lock.is_open and city.tide_lock.barriers.size() == 3, "all three district gates closed")
	for gate: Node3D in city.tide_lock.barriers:
		var walls := gate.find_children("*", "StaticBody3D", true, false)
		check(not walls.is_empty() and walls.all(func(w): return (w.collision_layer & EnemyBase.LAYER_WORLD) != 0), "gate has physical collision")
	for p: Vector2 in Lanes.PACKS:
		var found := false
		for pack: Node3D in get_tree().get_nodes_in_group(&"packs"):
			if pack.global_position.distance_to(Vector3(p.x, Y + 0.2, p.y)) < 0.1:
				found = true
				break
		check(found, "pack at %s" % p)
	check_patrol(city.watchman)
	check_cover(city)
	check_streets()
	await check_pursuit(city)
	print("WATCH ROUTES END ",bad," failed")
	get_tree().quit(0 if bad == 0 else 1)


func check(ok: bool, note: String) -> void:
	print("PASS " if ok else "FAIL ", note)
	if not ok:
		bad += 1


func clear_at(p: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.15, p - Vector3.UP * 0.20, EnemyBase.LAYER_WORLD)
	if space.intersect_ray(ray).is_empty():
		return false
	query.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * (capsule.height * 0.5 + 0.06))
	return space.intersect_shape(query, 1).is_empty()


func check_patrol(warden) -> void:
	capsule.height = warden.body_height
	capsule.radius = warden.body_radius
	var blocked: Array[int] = []
	for i in 360:
		# Check both the ideal ring and the straight walk between waypoints.
		var p := LayoutKit.on_ring(Vector3.ZERO, warden.ROAD, i, Y)
		var first := i - i % 15
		var a := LayoutKit.on_ring(Vector3.ZERO, warden.ROAD, first, Y)
		var b := LayoutKit.on_ring(Vector3.ZERO, warden.ROAD, first + 15, Y)
		if not clear_at(p) or not clear_at(a.lerp(b, (i - first) / 15.0)):
			blocked.append(i)
	check(blocked.is_empty(), "Warden %.2f m high, %.2f m radius, blocked angles %s" % [capsule.height, capsule.radius, blocked])


func check_streets() -> void:
	capsule.radius = 0.48
	capsule.height = 1.92
	var cells: Dictionary[Vector2i, bool] = {}
	for z in range(-138, 124):
		for x in range(-139, 126):
			if Vector2(x,z).length() >= 36.0 and clear_at(Vector3(x,Y,z)):
				cells[Vector2i(x,z)] = true
	var routes := search(cells)
	for p: Vector3 in Lanes.SEALS:
		var goal := Vector2i(roundi(p.x), roundi(p.z))
		var path: Array[Vector2i] = []
		var here := goal
		while here in routes and here != START:
			path.append(here)
			here = routes[here]
		check(here == START and path.size() > 0, "at street height to %s in %d metres" % [goal,path.size()])
		if path.is_empty():
			continue
		var avoid := Rect2i(path[path.size() >> 1] - Vector2i(4,4), Vector2i(9,9))
		check(search(cells, avoid).has(goal), "alternative to %s with %s blocked" % [goal, avoid])


func search(cells: Dictionary[Vector2i, bool], avoid := Rect2i()) -> Dictionary[Vector2i, Vector2i]:
	var previous: Dictionary[Vector2i, Vector2i] = {}
	if not cells.has(START):
		return previous
	var queue: Array[Vector2i] = [START]
	previous[START] = START
	var i := 0
	while i < queue.size():
		var p := queue[i]
		i += 1
		for d: Vector2i in LayoutMixes.STEPS:
			var next := p + d
			if cells.has(next) and not previous.has(next) and not avoid.has_point(next):
				previous[next] = p
				queue.append(next)
	return previous


func check_cover(city) -> void:
	var player := Net.local_player()
	var guard = city.watchman
	var start := player.global_position
	var patrol: Vector3 = guard.global_position
	capsule.height = 1.92
	capsule.radius = .48
	for spot: Vector3 in Districts.REFUGES:
		var pocket := Vector3(spot.x,Y,spot.z)
		var along := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(spot.y))
		var inward := Districts.inward(spot)
		var road := pocket + inward*10.
		guard.global_position = road
		player.global_position = road - inward*5.
		check(guard.sees(player),"visible before entering %s" % pocket)
		for k in range(-7,8):
			var step := pocket+along*k-inward*Districts.EXIT_OFFSET
			check(clear_at(step),"two unobstructed exits %s" % step)
		player.global_position = pocket + inward
		for k in range(-5,6):
			check(clear_at(pocket+inward*k*.24),"cross into recess %s" % pocket)
		for side in [-1.,1.]:
			guard.global_position = pocket - inward*1.15 + along*float(side)*4.5
			check(not guard.sees(player),"mouth hides the recess %s" % pocket)
		for delta in [-3.,0.,3.]:
			guard.global_position = road + along*float(delta)
			check(not guard.sees(player),"both sight rays blocked %s" % pocket)
	guard.global_position = patrol
	player.global_position = start


# Reproduce the failure of the original straight passage. A pursuing Warden
# could walk around the corner and regain sight before the three seconds elapsed.
func check_pursuit(city) -> void:
	var guard = city.watchman
	var player := Net.local_player()
	Game.debug_god_mode = true
	guard.global_position = Vector3(-42.75,Y,11.25)
	player.global_position = Vector3(-45,Y,8)
	check(guard.sees(player),"Warden sees the approach")
	guard.engage()
	player.global_position = Vector3(-47.58,Y,-1.93)
	player.velocity = Vector3.ZERO
	await get_tree().create_timer(2.5).timeout
	check(guard.in_combat and not guard.sees(player),"Warden searches outside the inner shutter")
	await get_tree().create_timer(.9).timeout
	check(not guard.in_combat and not guard.sees(player),"Warden disengages after losing sight")
