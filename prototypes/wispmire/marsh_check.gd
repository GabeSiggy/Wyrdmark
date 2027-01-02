class_name MarshCheck
extends RefCounted
## Plays the rough Wispmire's rules by itself: every way can be walked, the bog takes you back to firm
## ground, lamps hold, three great lights raise the hill, and the three fights begin in their new rooms.

var m: Marsh
var failed: int = 0
const DOORS: Array[String] = ["south", "north", "east", "west"]


func _init(marsh: Marsh) -> void:
	m = marsh


func _ok(good: bool, what: String) -> void:
	print(("  ok   " if good else "  FAIL ") + what)
	failed += 0 if good else 1


func _wait(seconds: float) -> void:
	await m.get_tree().create_timer(seconds).timeout


func _far(way: PackedVector3Array) -> float:
	var metres := 0.0
	for i in range(1, way.size()):
		metres += way[i].distance_to(way[i - 1])
	return metres


func run() -> void:
	Game.debug_god_mode = false
	var p := m.player
	var map := WalkMap.of(m)
	var tries := 0
	while map.path(m.spot("landing"), m.spot("cross")).is_empty() and tries < 1200:
		tries += 1
		await m.get_tree().physics_frame
	await _ways(map)
	var open := 0
	for d in DOORS:
		open += int(await _walks_in(d))
	_ok(open == 0, "OM8 all four doors of the hill are shut at the start")

	# OM7: step off the path.
	await _wait(0.5)
	var firm := m.spot("cross") + Vector3(0, 0.3, 3)
	p.global_position = firm
	await _wait(0.5)
	var health := p.health
	var deep := m.nearest_deep(firm, 40.0)
	p.global_position = Vector3(deep.x, m.ground_at(deep.x, deep.z) + 0.3, deep.z)
	await _wait(Marsh.NUMBERS.sink_seconds + 0.5)
	_ok(p.global_position.distance_to(firm) < 2.5 and p.health < health and not p.is_dead, "OM7 the bog gives you back where you went in, %d health poorer" % int(health - p.health))

	# OM6: lamps.
	var lamp := m.lamps["cross"]
	_ok(lamp.current_prompt(p) != "", "OM6 a dead lamp can be lit")
	p.global_position = Vector3(lamp.global_position.x + 2, firm.y, lamp.global_position.z)
	await _wait(0.2)
	var before := m.bog.sight_of(p)
	lamp.use(p)
	await _wait(0.2)
	_ok(before < 30.0 and m.bog.sight_of(p) == INF and lamp.current_prompt(p) == "", "OM6 a burning lamp holds the fog back (%d m before)" % int(before))
	_ok(p.respawn_point.distance_to(lamp.global_position) < 5.0, "OM6 you wake up at the last lamp you lit")

	var mare := m.dorcha
	p.global_position = m.spot("gallop") + Vector3(0, 0.5, 9)
	await _wait(1.0)
	var fought := mare.is_engaged
	p.die("Test")
	await _wait(Marsh.NUMBERS.wake_seconds + 1.0)
	_ok(fought and not p.is_dead and p.global_position.distance_to(lamp.global_position) < 8.0 and not mare.is_engaged and mare.health == mare.max_health, "OM6 after a death you wake at your last lamp, and the boss waits again")

	# The fights, each in its new room.
	for id: String in ["ring", "king", "gallop"]:
		if id == "gallop":
			_ok(not m.hill.risen, "OM8 two lights don't open the hill")
		await _fight(m.bosses[id], id)
		_ok(m.lamps[id].burning, "%s: the great lamp burns when its boss falls" % id)
		_ok(not m.false_lights.has(m.places[id].quarter), "%s: that quarter's false lights are gone" % id)
	await _wait(9.6)
	_ok(m.hill.risen and m.hill.gates.is_empty() and absf(m.hill.position.y) < 0.1, "OM8 the third light raises the hill and opens it")
	for d in DOORS:
		_ok(await _walks_in(d), "the %s door leads into the court" % d)
	_ok(_reaches(map, "landing", Vector3(0, Marsh.COURT_FLOOR, 8)), "enemies can follow you in")
	await _fight(m.queen, "court")
	print("marsh: %s" % ("ALL GOOD" if failed == 0 else "%d FAILED" % failed))
	m.get_tree().quit(mini(failed, 1))


## Pushes the player straight through a door of the hill. True if they end up in the court.
func _walks_in(door: String) -> bool:
	var p := m.player
	p.global_position = m.spot(door) + Vector3(0, 0.5, 0)
	var inward := -Vector3(p.global_position.x, 0, p.global_position.z).normalized()
	p.health = p.max_health
	for i in 600:
		p.velocity = Vector3.ZERO
		p.move_and_collide(inward * 0.1)
		p.move_and_collide(Vector3.DOWN * 0.1)
	print("  %s door: %.0f m from the middle, height %.1f" % [door, Vector2(p.global_position.x, p.global_position.z).length(), p.global_position.y])
	var inside := Vector2(p.global_position.x, p.global_position.z).length() < 27.0
	p.global_position = m.spot("south") + Vector3(0, 0.5, 2)
	await _wait(0.1)
	return inside


func _reaches(map: WalkMap, from: String, goal: Vector3) -> bool:
	var way := map.path(m.spot(from), goal)
	return not way.is_empty() and way[-1].distance_to(goal) < 3.0


func _ways(map: WalkMap) -> void:
	var bad := 0
	for w: Dictionary in m.ways:
		if w.kind == "hall":
			continue
		var mid: Array = w.points[w.points.size() / 2]
		var half := Vector3(mid[0], m.ground_at(mid[0], mid[1]), mid[1])
		for end: String in [w.from, w.to]:
			var from := m.stand(end)
			var way := map.path(from, half)
			var metres := _far(way)
			var drawn := float(w.length) * 0.5
			if way.is_empty() or way[-1].distance_to(half) > 2.5 or metres > drawn + 14.0:
				print("  FAIL %s to the middle of %s-%s: %.0f m, drawn %.0f, ends %.1f away" % [end, w.from, w.to, metres, drawn, way[-1].distance_to(half) if not way.is_empty() else -1.0])
				bad += 1
	_ok(bad == 0, "every way can be walked by an enemy, from both ends (%d ways)" % (m.ways.size() - 4))
	await _climb()


## Walks the player up the stair round the tower, steering only along it.
func _climb() -> void:
	var p := m.player
	var c := m.spot("tower") + Vector3(0, 0, -1)
	var r := MarshDressing.TOWER_R + 1.6
	p.global_position = c + Vector3(0.0, 0.6, r + 1.5)
	await m.get_tree().physics_frame
	var a := PI * 0.5
	var steps := 0
	while a < PI * 0.5 + TAU * MarshDressing.TURNS and steps < 4000:
		steps += 1
		var goal := c + Vector3(cos(a), 0, sin(a)) * r - p.global_position
		goal.y = 0
		if goal.length() < 0.5:
			a += 0.1
			continue
		p.velocity = goal.normalized() * 6.0 + Vector3.DOWN * 3.0
		p.move_and_slide()
	_ok(p.global_position.y > c.y + MarshDressing.DECK - 1.0, "the tower can be climbed (to %.0f m, %.0f above the path)" % [p.global_position.y, p.global_position.y - c.y])
	p.global_position = m.spot("landing") + Vector3(0, 0.5, 0)


func _fight(b: BossBase, id: String) -> void:
	var p := m.player
	p.health = p.max_health
	Game.debug_god_mode = true
	p.global_position = m.spot(id) + Vector3(0, 0.5, 9)
	await _wait(1.0)
	_ok(b.is_engaged, "%s begins when you walk in" % b.display_name)
	await _wait(6.0)
	_ok(Vector2(b.global_position.x - b.arena_center.x, b.global_position.z - b.arena_center.z).length() < float(m.places[id].radius) and absf(b.global_position.y - b.arena_center.y) < 2.5, "%s stays in the room" % b.display_name)
	b.health = 0.0
	b._die()
	await _wait(0.5)
	Game.debug_god_mode = false
