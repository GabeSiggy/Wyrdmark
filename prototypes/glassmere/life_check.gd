class_name GlassmereLifeCheck
extends RefCounted
## --life: a hidden player walks up to everything that lives here and checks what it does
## (specs/glassmere/living-forest.md). Run without a window: glassmere.tscn -- --autotest=glassmere --life

var w: Node3D
var you: Player
var failed: int = 0


func _init(forest: Node3D) -> void:
	w = forest


func run() -> void:
	WalkMap.make(w)
	w._bring_to_life()
	you = w._stand_in()
	you.rotation.y = 0.0
	await _wait(3.0)
	_places()
	await _hounds()
	await _stilled()
	await _crows()
	await _cinder()
	await _picker()
	await _animals()
	await _drop()
	await _hart()
	await _nessa()
	await _keeper()
	await _kiln()
	await _widow()
	await _lake()
	await _flip()
	print("living forest: %s" % ("ALL GOOD" if failed == 0 else "%d FAILED" % failed))
	w.get_tree().quit(mini(failed, 1))


func _say(good: bool, what: String) -> void:
	print("%s %s" % ["ok  " if good else "FAIL", what])
	failed += 0 if good else 1


func _wait(seconds: float) -> void:
	for i in ceili(seconds * Engine.physics_ticks_per_second):
		await w.get_tree().physics_frame


## Puts the player `far` metres from `at`, on open floor, looking at it (or away from it).
func _stand(at: Vector3, far: float, away: bool = false) -> void:
	var best := Vector3.INF
	for i in 32:
		var p := at + Vector3(cos(i * 0.5), 0, sin(i * 0.5)) * far
		if w.edge_at(p.x, p.z) < -1.0 and (best == Vector3.INF or w.edge_at(p.x, p.z) < w.edge_at(best.x, best.z)):
			best = p
	if best == Vector3.INF:
		best = at
	best.y = w.ground_at(best.x, best.z) + 0.2
	you.global_position = best
	you.velocity = Vector3.ZERO
	_look(at, away)


func _look(at: Vector3, away: bool = false) -> void:
	var to := at - you.global_position
	you.camera_yaw = atan2(-to.x, -to.z) + (PI if away else 0.0)
	you.camera_pitch = 0.0


func _pack(kind: StringName) -> ForestPack:
	for p: ForestPack in w.people.packs:
		if p.members().is_empty() or p.patrol_points.size() > 1:
			continue
		var all := true
		for m in p.members():
			all = all and (m as ForestEnemy).data.id == kind and not m.is_dead
		if all:
			return p
	return null


func _rest(p: ForestPack) -> void:
	for m in p.members():
		if not m.is_dead:
			m.kill()
	await _wait(0.5)


func _places() -> void:
	var off: Array[String] = []
	var count := 0
	for p: ForestPack in w.people.packs:
		for m in p.members():
			count += 1
			var at := m.global_position
			if w.edge_at(at.x, at.z) > -0.3 or absf(at.y - w.ground_at(at.x, at.z)) > 1.2:
				off.append("%s (%s) edge %.1f height %.1f" % [p.pack_name, m.display_name, w.edge_at(at.x, at.z), at.y - w.ground_at(at.x, at.z)])
			for id: StringName in w.people.life.quiet_places:
				if at.distance_to(w.spot(String(id))) < float(w.places[String(id)].radius):
					off.append("%s stands in quiet %s" % [m.display_name, id])
	_say(off.is_empty(), "%d enemies in %d packs stand on open floor, none in a quiet place %s" % [count, w.people.packs.size(), off])
	var close: Array[String] = []
	for i in w.people.posts.size():
		for j in i:
			var d: float = (w.people.posts[i] as Vector3).distance_to(w.people.posts[j])
			if d < w.people.life.pack_gap_metres:
				close.append("%s and %s %.0f m" % [w.people.packs[i].pack_name, w.people.packs[j].pack_name, d])
	_say(close.is_empty(), "no two packs stand on top of each other %s" % [close])


func _hounds() -> void:
	var p := _pack(&"briar_hound")
	_stand(p.global_position, 2.0 if p.asleep else 6.0)
	await _wait(1.0)
	var fighting := p.members().all(func(m: EnemyBase) -> bool: return m.in_combat)
	_say(fighting, "the whole hound pack wakes together")
	var most := 0
	var far := 0.0
	var went := 0.0
	var last: Vector3 = p.members()[0].global_position
	for i in 24:
		await _wait(0.25)
		most = maxi(most, p.members().filter(func(m: EnemyBase) -> bool: return (m as ForestEnemy).has_turn()).size())
		var gap := 0.0
		for m in p.members():
			gap = maxf(gap, m.global_position.distance_to(you.global_position))
		far += gap / 24.0
		went += last.distance_to(p.members()[0].global_position)
		last = p.members()[0].global_position
	_say(most <= 1, "%d of %d hounds attack at the same time" % [most, p.members().size()])
	_say(far > 2.5 and far < 12.0 and went > 8.0, "the others circle %.1f m away and keep moving (one ran %.0f m in 6 s)" % [far, went])
	await _rest(p)


func _stilled() -> void:
	var p := _pack(&"stilled")
	_stand(p.global_position, 7.0)
	p.engage_all(you) if p.has_method(&"engage_all") else p.members()[0].engage()
	var start: Array[Vector3] = []
	for m in p.members():
		start.append(m.global_position)
	var moved := 0.0
	for i in 10:
		_look(p.global_position)
		await _wait(0.3)
	# Only those in view count.
	for i in start.size():
		var m := p.members()[i] as ForestEnemy
		if m.is_watched():
			moved = maxf(moved, start[i].distance_to(m.global_position))
	_say(moved < 0.6, "the Stilled stand still while watched (moved %.2f m)" % moved)
	var before := _nearest(p)
	_look(p.global_position, true)
	await _wait(1.6)
	_say(_nearest(p) < before - 1.5 or _nearest(p) < 2.4, "behind your back they come: %.1f m, then %.1f m" % [before, _nearest(p)])
	await _rest(p)


func _nearest(p: ForestPack) -> float:
	var best := INF
	for m in p.members():
		best = minf(best, m.global_position.distance_to(you.global_position))
	return best


func _crows() -> void:
	var p := _pack(&"kite_crow")
	_stand(p.global_position, 5.0)
	var seen: Dictionary[int, bool] = {}
	var high := 0.0
	for i in 900:
		await w.get_tree().physics_frame
		for m in p.members():
			seen[(m as ForestEnemy).flight] = true
			high = maxf(high, m.global_position.y - you.global_position.y)
	_say(seen.size() >= 5 or (seen.has(ForestEnemy.Flight.DIVE) and seen.has(ForestEnemy.Flight.TIRED)), "crows take off, circle %.1f m up, dive, and sit tired in reach" % high)
	await _rest(p)


func _cinder() -> void:
	var p: ForestPack = null
	for q: ForestPack in w.people.packs:
		if q.pack_name == w.places["burnt"].name:
			p = q
	_stand(p.global_position, 8.0)
	await _wait(0.3)
	var one: EnemyBase = null
	for m in p.members():
		if (m as ForestEnemy).data.id == &"cinder_folk":
			one = m
	one.kill()
	await _wait(5.0)
	var fires := w.get_tree().get_nodes_in_group(LeafFire.FIRES)
	_say(not fires.is_empty() and (fires[0] as LeafFire).spots.size() > 1, "a dead cinder lights the leaves, and the fire runs to %d spots" % (0 if fires.is_empty() else (fires[0] as LeafFire).spots.size()))
	await _rest(p)


func _picker() -> void:
	var m: ForestEnemy = null
	for p: ForestPack in w.people.packs:
		for e in p.members():
			if (e as ForestEnemy).data.id == &"picker" and not e.is_dead:
				m = e as ForestEnemy
	_stand(m.global_position, 2.0)
	m.engage()
	var far := 0.0
	for i in 20:
		await _wait(0.25)
		far = maxf(far, m.global_position.distance_to(you.global_position))
	_say(far > m.data.habit_radius, "a picker with you between its stilts steps back (to %.1f m)" % far)
	await _rest(m.pack as ForestPack)


func _animals() -> void:
	for kind: StringName in [&"deer", &"bird", &"hare", &"fox"]:
		var herd: GlassmereWildlife.Herd = null
		for h: GlassmereWildlife.Herd in w.wildlife.herds:
			if h.species == kind and not h.caught and h.mood == GlassmereWildlife.Mood.CALM and h.home.length() > 60.0:
				herd = h
				break
		if herd == null:
			_say(false, "no calm %s anywhere" % kind)
			continue
		you.set_physics_process(false)
		you.global_position = herd.home + Vector3(float(herd.what.get("notice", 15.0)) * 0.9, 0.5, 0)
		await _wait(1.2)
		var looked := herd.mood
		you.global_position = herd.home + Vector3(1.5, 0.5, 0)
		var moods: Dictionary[int, bool] = {}
		var went := 0.0
		for i in 120:
			await w.get_tree().physics_frame
			moods[herd.mood] = true
			went = maxf(went, herd.beasts[0].at.distance_to(herd.home))
		you.set_physics_process(true)
		_say(moods.has(GlassmereWildlife.Mood.FLEE) or moods.has(GlassmereWildlife.Mood.GONE), "%s: mood %d as you come near, then off it goes, %.0f m in 2 s" % [kind, looked, went])


func _drop() -> void:
	var id := ""
	for k: String in w.places:
		if w.clearing_at(w.spot(k)) == k and w.places[k].kind == "fork":
			id = k
	_stand(w.spot(id), 3.0)
	you.health = you.max_health
	w.drop_watch._stayed = w.people.life.drop_after_seconds - 1.0
	w.drop_watch._here = id
	var before := w.get_child_count()
	await _wait(0.2)
	for i in 40:
		await _wait(0.2)
		if w.get_child_count() > before + 1 and you.in_combat():
			break
	var there := w.find_children("*", "Enemy", false, false).size() > 0
	_say(there, "after %.0f s in one clearing a Reflection lets go and lands" % w.people.life.drop_after_seconds)
	for e in w.find_children("*", "Enemy", false, false):
		(e as EnemyBase).kill()
	await _wait(0.5)


## The first real boss fight (specs/glassmere/briar-hart.md BH13, BH14). Its moves are tested in
## tests/autotest_briar_hart.gd. This checks that it fits in the forest.
func _hart() -> void:
	var f: GlassmereFights = w.fights
	var middle: Vector3 = w.spot("hart")
	_say(absf(f.hart.global_position.y - w.ground_at(middle.x, middle.z)) < 0.4 and f.active_boss() == null, "the Briar Hart grazes in the Rut")
	_say(not w.awakening.spots.has(&"hart"), "no hourglass stands in for it any more")
	you.global_position = middle + Vector3(-9, 0.5, 9)
	you.velocity = Vector3.ZERO
	await _wait(0.5)
	_say(f.active_boss() == f.hart and f.hart._walls.size() == 24, "the fight starts when you come near")
	var high := 0.0
	for piece in f.hart._walls:
		high = maxf(high, absf(piece.global_position.y - w.ground_at(piece.global_position.x, piece.global_position.z)))
	var loose := 0
	for piece in f.hart._walls:
		loose += 1 if w.edge_at(piece.global_position.x, piece.global_position.z) > 3.0 else 0
	_say(high < 0.1 and loose == 0, "its ring of thorns stands on the ground (%d pieces on a bank)" % loose)
	f.hart._wind_up_charge()
	await _wait(5.0)
	var held := true
	for b in f.hart.standing():
		held = held and absf(b.global_position.y - w.ground_at(b.global_position.x, b.global_position.z)) < 0.3
	_say(held and f.hart.trails() >= 1, "a wall grew on the forest floor")
	# You fall, and get up outside.
	Game.debug_god_mode = false
	you.take_damage(you.max_health * 50.0, &"physical", "Test")
	await _wait(4.0)
	Game.debug_god_mode = true
	_say(not you.is_dead and not f.hart.is_engaged and f.hart.standing().is_empty() and you.global_position.distance_to(middle) > 15.0, "after a death you stand outside, and it grazes again")
	you.global_position = middle + Vector3(0, 0.5, 8)
	await _wait(0.5)
	f.hart.kill()
	await _wait(0.5)
	_say(w.awakening.spots.has(&"hart") and w.awakening.door.left() == 3, "when it falls it leaves its Hour, which counts once you take it")


## Nessa on the Vane (specs/glassmere/nessa.md NG13, NG14). Her moves are tested in tests/autotest_nessa.gd.
func _nessa() -> void:
	var f: GlassmereFights = w.fights
	var n := f.nessa
	var middle: Vector3 = w.spot("nessa")
	_say(not w.awakening.spots.has(&"nessa") and absf(n.global_position.y - w.ground_at(n.global_position.x, n.global_position.z)) < 0.4, "Nessa stands on the Vane, and no hourglass")
	var low := 0
	for i in 72:
		var at := middle + Vector3(cos(i * TAU / 72.0), 0, sin(i * TAU / 72.0)) * 26.0
		low += 1 if w.ground_at(at.x, at.z) < middle.y - 4.0 else 0
	_say(low > 36, "the edge is a real drop on %d%% of the way round" % (low * 100 / 72))
	var bumpy := 0.0
	for i in 60:
		var at := middle + Vector3(cos(i * 0.9), 0, sin(i * 0.9)) * (i % 19)
		bumpy = maxf(bumpy, absf(w.ground_at(at.x, at.z) - middle.y))
	_say(bumpy < 0.8, "the top is flat enough to fight on (%.1f m)" % bumpy)
	var blocked := 0
	for s: Vector3 in w.solids:
		if Vector2(s.x - middle.x, s.y - middle.z).length() < 15.0:
			blocked += 1
	_say(blocked == 0 and n.shelters.size() == 3, "nothing but the feather and three stones in the way (%d)" % blocked)
	# Down the hill without a fight: back on top, for free.
	you.health = you.max_health
	for i in 72:
		var at := middle + Vector3(cos(i * TAU / 72.0), 0, sin(i * TAU / 72.0)) * 26.0
		if w.ground_at(at.x, at.z) < middle.y - 5.5:
			you.global_position = Vector3(at.x, w.ground_at(at.x, at.z) + 0.4, at.z)
			break
	await _wait(0.1)
	_say(you.global_position.y > middle.y - 1.0 and you.health == you.max_health, "whoever walks off the hill is carried back up")
	you.global_position = middle + Vector3(0, 0.5, 9)
	you.velocity = Vector3.ZERO
	await _wait(0.5)
	_say(f.active_boss() == n and n._walls.size() == 3, "the fight starts when you come near, and leaves close the three ridges")
	var door := f.door("nessa")
	_say(w.edge_at(door.x, door.z) < 0.0 and f._flat(door, middle) > n.arena_radius + 2.0, "you would start on the ridge")
	Game.debug_god_mode = false
	you.take_damage(you.max_health * 50.0, &"physical", "Test")
	await _wait(4.0)
	Game.debug_god_mode = true
	_say(not you.is_dead and not n.is_engaged and f._flat(you.global_position, middle) > n.arena_radius, "after a death you stand on the ridge, and she waits again")
	you.global_position = middle + Vector3(0, 0.5, 9)
	await _wait(0.5)
	n.kill()
	await _wait(0.5)
	_say(w.awakening.spots.has(&"nessa"), "when she falls she leaves her Hour")


## The Last Orchardist (specs/glassmere/orchardist.md LO11). The moves are tested in tests/autotest_orchardist.gd.
func _keeper() -> void:
	var f: GlassmereFights = w.fights
	var k := f.keeper
	var middle: Vector3 = w.spot("orchard")
	_say(not w.awakening.spots.has(&"orchard") and k.trees.size() == 8 and absf(k.global_position.y - w.ground_at(middle.x, middle.z)) < 0.4, "the Last Orchardist stands in the orchard, and no hourglass")
	var shut := 0
	for t in k.trees:
		for way: Dictionary in w.ways:
			for q: Array in way.points:
				shut += 1 if Vector2(t.global_position.x - q[0], t.global_position.z - q[1]).length() < 1.3 else 0
	_say(shut == 0, "no tree stands in the middle of a path (%d)" % shut)
	you.global_position = middle + Vector3(0, 0.5, 9)
	you.velocity = Vector3.ZERO
	await _wait(0.5)
	_say(f.active_boss() == k and k._walls.size() == 4, "the fight starts when you come near, and the four gates close")
	var c := k._hang(you.global_position, false)
	_say(c.contains(you.global_position), "a cut hangs over the grass")
	var door := f.door("orchard")
	_say(w.edge_at(door.x, door.z) < 0.0 and f._flat(door, middle) > k.arena_radius + 2.0, "you would start outside a gate")
	Game.debug_god_mode = false
	you.take_damage(you.max_health * 50.0, &"physical", "Test")
	await _wait(4.0)
	Game.debug_god_mode = true
	_say(not you.is_dead and not k.is_engaged and k.cuts.is_empty() and f._flat(you.global_position, middle) > k.arena_radius, "after a death you stand outside, and the air is clear")
	you.global_position = middle + Vector3(0, 0.5, 9)
	await _wait(0.5)
	k.kill()
	await _wait(0.5)
	_say(w.awakening.spots.has(&"orchard"), "when they fall they leave their Hour")


## The Hollow Kiln (specs/glassmere/kiln.md HK12). The moves are tested in tests/autotest_hollow_kiln.gd.
func _kiln() -> void:
	var f: GlassmereFights = w.fights
	var k := f.kiln
	var middle: Vector3 = w.spot("kiln")
	_say(not w.awakening.spots.has(&"kiln") and absf(k.global_position.y - w.ground_at(middle.x, middle.z)) < 0.4, "the Hollow Kiln stands in Ember Court, and no hourglass")
	var steep := 0.0
	var out := 0
	for s in k.leaves.spots:
		steep = maxf(steep, absf(s.at.y - middle.y))
		out += 1 if w.edge_at(s.at.x, s.at.z) > 0.0 else 0
	_say(steep < 1.0 and out == 0, "all its leaves lie on flat, open ground (%.1f m)" % steep)
	you.global_position = middle + Vector3(0, 0.5, 9)
	you.velocity = Vector3.ZERO
	await _wait(0.5)
	_say(f.active_boss() == k and k._walls.size() == k.door_centers.size() and k._walls.size() >= 3, "the fight starts when you come near, and its %d ways close" % k._walls.size())
	_say(k.leaves.light(k.leaves.spots[0].at, 1.0) > 0, "the leaves burn")
	var door := f.door("kiln")
	_say(w.edge_at(door.x, door.z) < 0.0 and f._flat(door, middle) > k.arena_radius + 2.0, "you would start outside it")
	Game.debug_god_mode = false
	you.take_damage(you.max_health * 50.0, &"physical", "Test")
	await _wait(4.0)
	Game.debug_god_mode = true
	_say(not you.is_dead and not k.is_engaged and k.leaves.share_left() == 1.0 and f._flat(you.global_position, middle) > k.arena_radius, "after a death you stand outside, and the leaves are back")
	you.global_position = middle + Vector3(0, 0.5, 9)
	await _wait(0.5)
	k.kill()
	await _wait(0.5)
	_say(w.awakening.spots.has(&"kiln"), "when it falls it leaves its Hour")


## The Widow (specs/glassmere/widow.md WU12). The moves are tested in tests/autotest_widow.gd.
func _widow() -> void:
	var f: GlassmereFights = w.fights
	var b := f.widow
	_say(w.awakening.spots.is_empty() or not w.awakening.spots.has(&"widow"), "the Widow sits in the cellar, and no hourglass")
	_say(b._lights.size() > 0 and b.candles.size() == 8, "her cellar has lamps and eight candles")
	you.global_position = f.door("widow")
	you.velocity = Vector3.ZERO
	await _wait(0.5)
	_say(not b.is_engaged and absf(b.global_position.y - b.home.y) < 0.5, "at the foot of the stairs she doesn't notice you yet")
	you.global_position = b.arena_center + Vector3(0, 0.4, 5)
	await _wait(0.5)
	_say(f.active_boss() == b, "the fight starts when you come near")
	_stand(w.spot("burnt"), 3.0)
	await _wait(0.5)
	_say(not b.is_engaged, "you can leave by the stairs, and then she weaves on")
	you.global_position = b.arena_center + Vector3(0, 0.4, 5)
	you.velocity = Vector3.ZERO
	await _wait(0.5)
	Game.debug_god_mode = false
	you.take_damage(you.max_health * 50.0, &"physical", "Test")
	await _wait(4.0)
	Game.debug_god_mode = true
	_say(not you.is_dead and not b.is_engaged and you.global_position.distance_to(f.door("widow")) < 1.5, "after a death you stand at the stairs")
	you.global_position = b.arena_center + Vector3(0, 0.4, 5)
	await _wait(0.5)
	b.kill()
	await _wait(0.5)
	_say(w.awakening.spots.has(&"widow"), "when she falls she leaves her Hour")


func _lake() -> void:
	var a: GlassmereAwakening = w.awakening
	_say(a.thorns.size() == 4, "thorns close all four jetties")
	var jetty: Vector3 = w.spot("s7")
	var inwards := -Vector3(jetty.x, 0, jetty.z).normalized()
	var from := jetty + Vector3.UP * 1.2
	_say(_hit(from, from + inwards * 9.0), "you can't walk through them")
	# Down into the cellar and back, as a player would.
	you.global_position = GlassmereDressing.CELLAR + Vector3(-4, 0.5, 6)
	you.velocity = Vector3.ZERO
	await _wait(1.0)
	_say(absf(you.global_position.y - GlassmereDressing.CELLAR.y) < 1.0, "the cellar has a floor (%.1f m)" % (you.global_position.y - GlassmereDressing.CELLAR.y))
	a.boss_fell(&"widow")
	a.boss_fell(&"widow")
	a.boss_fell(&"kiln")
	_say(not a.awake and a.door.left() == 1, "two bosses, the Widow and the Kiln, are not enough")
	_stand(w.spot("nessa"), 4.0)
	await _wait(0.3)
	a.boss_fell(&"nessa")
	await _wait(1.0)
	_say(a.awake and w.wildlife.stopped, "the third opens it: she wakes, and everything stops")
	var spots: Array[Vector3] = []
	for p: ForestPack in w.people.packs:
		for m in p.members():
			spots.append(m.global_position)
	await _wait(6.5)
	var k := 0
	var moved := 0.0
	for p: ForestPack in w.people.packs:
		for m in p.members():
			moved = maxf(moved, spots[k].distance_to(m.global_position))
			k += 1
	_say(moved < 0.01, "nobody in the forest moves while she looks (%.2f m)" % moved)
	var you_eye := you.global_position + Vector3.UP * 1.6
	var looks: Vector3 = (a.neck.global_basis * Vector3.BACK).normalized()
	var off := rad_to_deg(looks.angle_to(you_eye - a.neck.global_position))
	_say(off < 20.0, "her face points at you (%.0f degrees off), %.0f m away" % [off, a.face().distance_to(you_eye)])
	await _wait(11.0)
	_say(a.looking == 0.0 and not w.wildlife.stopped and a.thorns.is_empty() and not _hit(from, from + inwards * 9.0), "then time goes on and the thorns are gone")


func _hit(from: Vector3, to: Vector3) -> bool:
	return not w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, EnemyBase.LAYER_WORLD)).is_empty()


func _flip() -> void:
	# The queen on the lake (specs/glassmere/queen.md). Her moves are tested in tests/autotest_queen.gd.
	var q: StillQueen = w.fights.queen
	_say(q != null and not q.is_engaged and not w.queen_below.visible, "the lake is empty, until you step onto it")
	you.global_position = w.fights.door("queen")
	you.velocity = Vector3.ZERO
	await _wait(0.5)
	_say(not q.is_engaged and you.is_on_floor(), "you can stand at the edge")
	you.global_position = Vector3(4, -8.6, 12)
	await _wait(0.5)
	_say(w.fights.active_boss() == q and q.hours.size() == w.awakening.door.fallen.size(), "then she rises, and you hold %d Hours" % q.hours.size())
	Game.debug_god_mode = false
	you.take_damage(you.max_health * 50.0, &"physical", "Test")
	await _wait(4.0)
	Game.debug_god_mode = true
	_say(not you.is_dead and not q.is_engaged and you.global_position.distance_to(w.fights.door("queen")) < 1.5, "after a death you stand at the edge, and she is gone")
	you.global_position = Vector3(4, -8.6, 12)
	you.velocity = Vector3.ZERO
	_look(Vector3.ZERO)
	await _wait(4.0)
	q.health = q.max_health * 0.3
	q.phase = 2
	while w.flip == null:
		await w.get_tree().process_frame
	var f: GlassmereFlip = w.flip
	var jump := 0.0
	var turn := 0.0
	var last := f.eye.global_transform
	var was := false
	for i in int(w.people.life.fall_seconds * Engine.physics_ticks_per_second) + 30:
		await w.get_tree().process_frame
		if not f._falls:
			break
		if f.turned != was:
			# What was on screen must stay where it was: compare through the turn.
			var mirrored := Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 2.0 * GlassmereFlip.AXIS, 0)) * last
			jump = mirrored.origin.distance_to(f.eye.global_position)
			turn = rad_to_deg(mirrored.basis.get_rotation_quaternion().angle_to(f.eye.global_basis.get_rotation_quaternion()))
			was = f.turned
		last = f.eye.global_transform
	_say(was and jump < 3.5 and turn < 4.0, "the world turns in one frame and the picture doesn't jump (%.1f m, %.1f degrees, one frame of falling)" % [jump, turn])
	await _wait(2.0)
	_say(you.is_on_floor() and absf(you.global_position.y) < 0.3, "you stand on the other forest's lake (height %.2f m)" % you.global_position.y)
	var feet := (w.queen_above as Node3D).global_position
	var up := (w.queen_above as Node3D).global_basis.y.normalized()
	_say(up.y > 0.99 and absf(feet.y) < 0.5, "the queen stands upright there, her face %.0f m up" % (w.awakening as GlassmereAwakening).face().y)
	_say(q.stood and q.phase == 3 and w.fights.active_boss() == q, "she goes on fighting, as a giant: you reach her foot")
	_say(q.look().whole == w.queen_above and not you.global_position.distance_to(q.global_position) > 60.0, "the giant is the one that hung over you")
	await _wait(8.0)
	_say(q.trees.size() > 0 or q.doing != StillQueen.Doing.FIGHT, "trees fall")
	Game.debug_god_mode = false
	you.take_damage(you.max_health * 50.0, &"physical", "Test")
	await _wait(3.6)
	Game.debug_god_mode = true
	_say(not you.is_dead and you.global_position.y > -1.0 and absf(q.health / q.max_health - 0.3) < 0.05, "after a death the last stand starts again, up here")
	q.kill()
	await _wait(1.0)
	_say(q.is_dead and w.fights.active_boss() == null, "she kneels and time goes on")
