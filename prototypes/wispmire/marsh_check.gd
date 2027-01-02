class_name MarshCheck
extends RefCounted
## Plays the swamp's rules by itself: every place can be waded to, lamps hold, what hides stays hidden and
## then bites, the fights begin in their rooms, and each dead boss weakens the queen.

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
	while map.path(m.spot("landing"), m.spot("reeds")).is_empty() and tries < 1200:
		tries += 1
		await m.get_tree().physics_frame
	_ways(map)
	await _climb()
	await _wade()
	await _wanderers()
	await _hunters()

	# OM6: lamps.
	var lamp := m.lamps["offer"]
	_ok(lamp.current_prompt(p) != "", "OM6 a dead lamp can be lit")
	var firm := m.spot("offer") + Vector3(0, 0.3, 0)
	p.health = p.max_health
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
		var was := m.queen.max_health
		await _fight(m.bosses[id], id)
		_ok(m.lamps[id].burning, "%s: the great lamp burns when its boss falls" % id)
		_ok(m.queen.max_health < was, "%s: the queen weakens, %d to %d" % [id, int(was), int(m.queen.max_health)])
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
	for i in 500:
		p.velocity = inward * 6.0 + Vector3.DOWN * 3.0
		p.move_and_slide()
	print("  %s door: %.0f m from the middle, height %.1f" % [door, Vector2(p.global_position.x, p.global_position.z).length(), p.global_position.y])
	var inside := Vector2(p.global_position.x, p.global_position.z).length() < 27.0
	p.global_position = m.spot("south") + Vector3(0, 0.5, 2)
	await _wait(0.1)
	return inside


func _reaches(map: WalkMap, from: String, goal: Vector3) -> bool:
	var way := map.path(m.spot(from), goal)
	return not way.is_empty() and way[-1].distance_to(goal) < 3.0


## OM1: an enemy finds a way from the ferry to every place and to the hill's four doors.
func _ways(map: WalkMap) -> void:
	var bad := 0
	for id: String in m.places:
		if id == "court":
			continue
		var goal := m.stand(id)
		var way := map.path(m.stand("landing"), goal)
		if way.is_empty() or Vector2(way[-1].x - goal.x, way[-1].z - goal.z).length() > 3.0:
			print("  FAIL no way to %s, ends %.1f away" % [id, way[-1].distance_to(goal) if not way.is_empty() else -1.0])
			bad += 1
	_ok(bad == 0, "OM1 every place can be reached from the ferry (%d places)" % (m.places.size() - 1))


## OM1: the player's own body wades from the ferry to the Whispering Reeds, along the way an enemy would take.
func _wade() -> void:
	var p := m.player
	var way := WalkMap.of(m).path(m.stand("landing"), m.stand("reeds"))
	p.global_position = m.stand("landing") + Vector3(0, 0.4, 0)
	# This is about the ground. An enemy wandering through the line would stop a walker that can't step aside.
	var mask := p.collision_mask
	p.collision_mask = EnemyBase.LAYER_WORLD
	var deepest := 0.0
	for goal in way:
		for i in 900:
			var to := goal - p.global_position
			to.y = 0.0
			if to.length() < 0.4:
				break
			p.velocity = to.normalized() * 6.0 + Vector3.DOWN * 3.0
			p.move_and_slide()
			deepest = maxf(deepest, Marsh.WATER - p.global_position.y)
	p.collision_mask = mask
	var there := Vector2(p.global_position.x - m.spot("reeds").x, p.global_position.z - m.spot("reeds").z).length()
	_ok(there < 2.0 and deepest > 0.25 and deepest < 0.8, "OM1 you can wade from the ferry to the reeds, %.2f m deep at most" % deepest)
	await _wait(0.1)


## OM9: there are enemies you can see, they stand in reachable water, and the bands keep wading.
func _wanderers() -> void:
	var p := m.player
	var map := WalkMap.of(m)
	var lost := 0
	var bands: Array[Pack] = []
	for pack in m.packs:
		if pack.patrol_points.size() > 1:
			bands.append(pack)
		for e in pack.members():
			var way := map.path(m.stand("landing"), e.global_position)
			if way.is_empty() or Vector2(way[-1].x - e.global_position.x, way[-1].z - e.global_position.z).length() > 2.0:
				lost += 1
				print("  FAIL %s of %s stands inside something at %s" % [e.display_name, pack.pack_name, e.global_position])
	_ok(lost == 0, "OM9 %d groups and %d bands, all in water you can reach" % [m.packs.size() - bands.size(), bands.size()])
	p.global_position = m.stand("landing") + Vector3(0, 0.3, 0)
	var before := bands.map(func(b: Pack) -> Vector3: return b.global_position)
	await _wait(3.0)
	var moved := 0
	for i in bands.size():
		moved += int(bands[i].global_position.distance_to(before[i]) > 2.0)
	_ok(moved == bands.size(), "OM9 every band is on its way")
	var group := m.packs.filter(func(b: Pack) -> bool: return b.pack_name == "Wanderers")[0] as Pack
	p.global_position = group.global_position + Vector3(0, 0.3, 8)
	await _wait(1.5)
	_ok(group.is_engaged() and group.members()[0].visible, "OM9 a group you can see comes for you")
	p.health = p.max_health
	p.global_position = m.stand("landing") + Vector3(0, 0.3, 0)
	for pack in m.packs:
		if pack.is_engaged():
			pack.reset_pack()


## AM1 to AM6, once for each kind of thing that hides.
func _hunters() -> void:
	var p := m.player
	for kind: String in ["mudjaw", "blackpike", "bog_riser"]:
		var k := -1
		for i in m.lurkers.size():
			if m.lurkers[i][0] == kind and (k < 0 or m.hidden[i].position.distance_to(m.spot("ford")) > m.hidden[k].position.distance_to(m.spot("ford"))):
				k = i
		var e := m.hidden[k].members()[0] as Ambusher
		var side := Vector3(e.data.ambush_reach + 4.0, 0.3, 0)
		for i in 16:
			var at := e.global_position + side.rotated(Vector3.UP, TAU * i / 16.0)
			p.global_position = at
			if m.edge_at(at.x, at.z) < -2.0 and e.sees(p):
				break
		p.health = p.max_health
		await _wait(0.6)
		_ok(not e.visible and not e.in_combat and e.collision_layer == 0 and not e.can_tab_to(), "AM1 a %s can't be seen or targeted from %d m" % [e.display_name, int(p.global_position.distance_to(e.global_position))])
		p.global_position = e.global_position + Vector3(2.6, 0.2, 0)
		var start := Game.time
		while not e.visible and Game.time - start < 3.0:
			await m.get_tree().process_frame
		var warned := Game.time - start
		await _wait(0.9)
		_ok(e.visible and warned < 1.0 and p.health < p.max_health, "AM2 to AM4 it is on you %.1f s after you come near, and bites for %d" % [warned, int(p.max_health - p.health)])
		if e.data.ambush_dive_after > 0.0:
			await _wait(e.data.ambush_dive_after + 0.4)
			var dived := not e.visible
			p.health = p.max_health
			await _wait(4.0)
			_ok(dived and p.health < p.max_health, "AM5 it goes under and comes again")
		p.health = p.max_health
		m.hidden[k].go_home()
		_ok(not e.visible and e.global_position.distance_to(e.spawn_position) < 0.5, "AM6 when it loses you it hides again")
		e.kill()
		await _wait(0.2)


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
		var lean := Basis(Vector3.BACK, deg_to_rad(-MarshDressing.LEAN))
		var goal := c + lean * Vector3(cos(a) * r, p.global_position.y - c.y, sin(a) * r) - p.global_position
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
