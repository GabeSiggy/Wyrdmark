extends Node
## Checks one of Saltgrave's six ways in (dungeon spec D40 to D48). Run once per start:
##   godot --headless --fixed-fps 60 --path . res://scenes/saltgrave_barrow.tscn -- --autotest=starts --start=camp --party=5
## It walks an invisible player-sized capsule along the route to be sure nothing blocks it and there
## is floor all the way, opens every lock the way a player would, and checks packs and checkpoints.

## The route of each start down to the cove: x, z. A lock is named where it stands.
const ROUTES := {
	&"shingle": [Vector2(0, -2)],
	&"cave": [Vector2(50, -9), Vector2(50, -22), Vector2(36, -32), Vector2(32, -35), Vector2(18, -35), Vector2(3, -46)],
	&"reef": [Vector2(0, 72), Vector2(0, 40), Vector2(0, -2)],
	&"headland": [Vector2(0, 72), Vector2(0, 40), Vector2(0, -2)],
	&"ship": [Vector2(0, 134), Vector2(-9, 127), Vector2(-9, 98), Vector2(0, 94), "gangplank", Vector2(0, 72), Vector2(0, 40), Vector2(0, -2)],
	&"camp": [Vector2(0, 128), Vector2(-9, 115), Vector2(-10, 92), Vector2(0, 84), "camp_gate", Vector2(0, 72), Vector2(0, 40), Vector2(0, -2)],
}
const REST := [Vector2(0, -52), Vector2(0, -98), Vector2(0, -152), Vector2(0, -187), Vector2(35, -187), Vector2(0, -187), Vector2(-35, -187), Vector2(0, -187), Vector2(0, -197), "sealed_gate", Vector2(0, -205)]

var _fails: int = 0
var d: Node3D
var run: SaltgraveRun
var p: Player


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_fails += 1


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ready() -> void:
	await wait(0.8)
	d = get_tree().current_scene
	run = d.run
	p = d.player
	var id := StringName(run.start["id"])
	var n := Game.party_size
	print("start %s, party of %d" % [id, n])
	check(id == Game.forced_start and p.global_position.distance_to(d.starts.arrival) < 1.5 and p.is_on_floor(), "D40 the player stands at %s" % run.start["name"])
	check(run.current_section == 0, "D41 the tracker names the first area: %s" % run.sections[0]["name"])
	_check_party_size(n)
	check(is_equal_approx(run.par_seconds, Game.ladder.par_for(&"saltgrave") + float(run.start["extra_seconds"])) and run.low_tide_limit() > 1200.0, "D47 the par and Low Tide clocks grow with the start")
	# No fights while we look at the building work.
	Game.debug_god_mode = true
	for e in get_tree().get_nodes_in_group(&"enemies"):
		(e as Node).process_mode = Node.PROCESS_MODE_DISABLED
		(e as Node).set_physics_process(false)
	_check_pack_homes()
	await _check_doorways()
	await _walk(ROUTES[id] + REST)
	if id != &"shingle":
		await _check_checkpoint(id)
	var hole := get_tree().current_scene.find_children("*", "Blowhole", true, false)
	if not hole.is_empty():
		await _check_blowhole(hole[0])
	_check_net_state()
	print("starts autotest: %d failed" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _check_party_size(n: int) -> void:
	var dd := Game.dungeon_data()
	check(is_equal_approx(Game.enemy_health_scale(), dd.health_by_party_size[n - 1]), "D46 enemies have the health for %d players" % n)
	var right := true
	for node in get_tree().get_nodes_in_group(&"packs"):
		var pk := node as Pack
		if pk.patrol_points.is_empty() and pk.extras.size() >= n - 1:
			right = right and pk.members().size() == pk.core.size() + n - 1
	check(right, "D46 packs grow by one enemy per extra player")
	var section_packs := 0
	var short := 0
	for s in run.sections:
		for pk: Pack in s["packs"]:
			section_packs += 1
			if pk.members().size() < 2 + mini(n - 1, 2):
				short += 1
	check(section_packs > 0 and short == 0, "D46 no pack on the route is too small for %d players" % n)


## A pack that resets after a wipe goes back to its own spot.
func _check_pack_homes() -> void:
	var worst := 0.0
	for s in run.sections:
		for pk: Pack in s["packs"]:
			for m in pk.members():
				worst = maxf(worst, Vector2(m.spawn_position.x - pk.global_position.x, m.spawn_position.z - pk.global_position.z).length())
	check(worst < 12.0, "D3 every enemy's home is beside its pack (worst %.1f m)" % worst)


## Packs that live in a room come out to you. Real enemies, a player who stands still and can't die.
func _check_doorways() -> void:
	for s in run.sections:
		for pk: Pack in s["packs"]:
			if pk.doorways.is_empty():
				continue
			var e := pk.members()[0]
			var mid := pk.room.get_center()
			# Wait on the far side of a wall: across the hall, in the store room or in the other lane.
			var door := pk.doorways[0]
			var out := (door - Vector3(mid.x, door.y, mid.y)).normalized()
			var spot := door + out * 2.0 + out.cross(Vector3.UP) * (9.0 if pk.pack_name.contains("guard") else 4.0)
			if pk.pack_name.contains("crew"):
				spot = Vector3(-signf(mid.x) * 9.0, door.y, mid.y - 6.0)
			p.global_position = spot + Vector3(0, 0.3, 0)
			e.process_mode = Node.PROCESS_MODE_INHERIT
			e.set_physics_process(true)
			(e as Enemy).engage()
			var near := false
			for i in 260:
				p.global_position = Vector3(spot.x, p.global_position.y, spot.z)
				await wait(0.1)
				if e.global_position.distance_to(p.global_position) < (e as Enemy).data.attack_range + 0.5 and not pk.room.has_point(Vector2(e.global_position.x, e.global_position.z)):
					near = true
					break
			check(near or (e as Enemy).data.attack_range > 10.0, "D49 %s comes out of its room to reach you (%s, %.0f m away)" % [pk.pack_name, e.display_name, e.global_position.distance_to(p.global_position)])
			e.reset_enemy()
			e.process_mode = Node.PROCESS_MODE_DISABLED
			e.set_physics_process(false)
	p.global_position = d.starts.arrival
	await wait(0.3)


# ------------------------------------------------------------ walking the route

func _walk(route: Array) -> void:
	var at := Vector2.INF
	var y := p.global_position.y
	var length := 0.0
	for stop: Variant in route:
		if stop is String:
			await _open(stop, Vector3(at.x, y, at.y))
			continue
		if at != Vector2.INF:
			var trouble := _leg(at, stop, y)
			y = trouble["y"]
			length += at.distance_to(stop)
			if trouble["what"] != "":
				check(false, "D41 the way from %s to %s: %s" % [at, stop, trouble["what"]])
				y = _floor_at(stop, y + 6.0, 14.0)
		at = stop
	check(true, "D41 walked %d m from the start to Morrigh's door" % int(length))


## Slides a player-sized capsule from a to b, half a metre at a time.
func _leg(a: Vector2, b: Vector2, y: float) -> Dictionary:
	var steps := ceili(a.distance_to(b) / 0.5)
	for i in range(1, steps + 1):
		var here := a.lerp(b, float(i) / steps)
		var ground := _floor_at(here, y + 1.2, 3.0)
		if is_nan(ground):
			return {"y": y, "what": "no floor at %s" % here}
		if ground - y > 0.55:
			return {"y": ground, "what": "a step of %.2f m at %s" % [ground - y, here]}
		y = ground
		if _solid_at(Vector3(here.x, y + 1.35, here.y)):
			return {"y": y, "what": "something solid at %s" % here}
	return {"y": y, "what": ""}


func _floor_at(at: Vector2, from: float, drop: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, from, at.y), Vector3(at.x, from - drop, at.y), EnemyBase.LAYER_WORLD)
	var hit := d.get_world_3d().direct_space_state.intersect_ray(q)
	return hit["position"].y if hit.has("position") else NAN


func _solid_at(at: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.4
	c.height = 1.7
	q.shape = c
	q.transform.origin = at
	q.collision_mask = EnemyBase.LAYER_WORLD
	return not d.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


# ------------------------------------------------------------ locks

func _open(id: String, before: Vector3) -> void:
	var gate := run.gates[id] as RouteGate
	var beyond := Vector2(0, gate.global_position.z)
	check(not gate.is_open and _leg(Vector2(before.x, before.z), beyond, before.y)["what"] != "", "D43 %s blocks the way" % id)
	var done := 0
	for i in gate.switches.size():
		if gate.is_open:
			break
		var sw := gate.switches[i]
		if not sw.guards.is_empty():
			p.global_position = sw.global_position + Vector3(0, 0.3, 0)
			await wait(2.6)
			check(not sw.is_done, "D43 lock %d of %s holds while its guards live" % [i + 1, id])
			# The bell needs only one side's crew.
			for g in sw.guards:
				g.skip()
				if sw.any_guard:
					break
		p.global_position = sw.global_position + Vector3(0, 0.3, 0)
		await wait(2.6)
		done += 1
		check(sw.is_done, "D43 standing at lock %d of %s opens it" % [i + 1, id])
		check(gate.is_open == (done >= gate.needed), "D44 %s: %d of %d done" % [id, done, gate.needed])
	await wait(0.2)
	check(gate.is_open, "D43 %s is open" % id)
	if id == "sealed_gate":
		check(done == (2 if Game.party_size >= 4 else 1), "D44 %d players break %d seals" % [Game.party_size, done])
	if id == "camp_gate":
		check(done == 3, "D44 three captives are enough")


func _check_checkpoint(id: StringName) -> void:
	# Go back to the start, then step from area to area.
	for s in run.sections:
		if s.has("checkpoint"):
			var want: Vector3 = s["checkpoint"]
			p.global_position = want + Vector3(0, 0.2, -1)
			await wait(0.3)
			check(run.checkpoint.distance_to(want) < 0.1 and p.respawn_point.distance_to(want) < 0.1, "D42 entering %s saves a checkpoint" % s["name"])
	if id == &"cave":
		check(run.checkpoint.distance_to(d.starts.arrival) < 1.0, "D42 the cave is short, so its start is the checkpoint")


func _check_blowhole(hole: Blowhole) -> void:
	Game.debug_god_mode = false
	p.auras.remove(&"soaked")
	p.health = p.max_health
	var enemy := (run.sections[0]["packs"][0] as Pack).members()[0]
	var foe: EnemyBase = null
	for n in get_tree().get_nodes_in_group(&"enemies"):
		if not (n as EnemyBase).is_dead:
			foe = n
			break
	if foe == null:
		foe = enemy
	foe.global_position = hole.global_position + Vector3(1.2, 0.2, 0)
	var hurt := false
	for i in 100:
		if p.global_position.distance_to(hole.global_position) > 1.5:
			p.global_position = hole.global_position + Vector3(-0.8, 0.3, 0)
		await wait(0.1)
		if p.health < p.max_health - 1.0:
			hurt = true
			break
	check(hurt and p.is_soaked(), "D45 a blowhole hurts and Soaks a player on it")
	check(foe.auras.has(&"soaked"), "D45 it Soaks an enemy on it")
	Game.debug_god_mode = true


func _check_net_state() -> void:
	var s := run.net_state()
	var ok: bool = (s["locks"] as Dictionary).size() == run.gates.size()
	for id: String in run.gates:
		ok = ok and s["locks"][id][0] == true
	check(ok, "D43 friends are told which gates are open")
