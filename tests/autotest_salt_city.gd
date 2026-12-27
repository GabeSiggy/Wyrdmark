extends Node
## The Salt Court as one dungeon: the F11 key goes round all seven bosses, each one starts when you walk
## up to it and nobody else starts with it, a wipe puts you back at the door, and the sea comes in
## after the three street bosses.

var level: Node3D
var run: SaltCourtRun
var me: Player
var bad: int = 0


func _ready() -> void:
	await get_tree().create_timer(0.6).timeout
	level = get_tree().current_scene as Node3D
	run = level.get(&"run") as SaltCourtRun
	me = Net.local_player()
	Game.debug_god_mode = true
	_check(run.current_section >= 0 and run.sections[run.current_section]["name"] == "Wreckers' Cove", "you start in the cove")
	_check(run.by_id.size() == 7, "seven bosses")
	await _floors()
	for id in SaltCourtRun.ORDER:
		run.skip_section()
		await _wait(0.6)
		_check(me.global_position.distance_to(run.entries[id]) < 2.5, "%s: F11 puts you at the door (%s, door %s)" % [id, me.global_position, run.entries[id]])
		_check(_fighting().is_empty() or _fighting() == [id], "%s: nobody else is fighting: %s" % [id, _fighting()])
		var b := run.by_id[id]
		if id == &"dahan":
			await _wait(1.8)
			_check(run.flooded, "the sea is in for Dahan")
		me.global_position = b.arena_center.lerp(me.global_position, 0.5) + Vector3(0, 0.3, 0)
		await _wait(0.5)
		_check(b.is_engaged and _fighting() == [id], "%s starts alone: %s" % [id, _fighting()])
		await _wait(6.0)
		_check(absf(b.global_position.y - b.arena_center.y) < 4.0, "%s stands on the floor (%.1f)" % [id, b.global_position.y - b.arena_center.y])
		_check(run.area_of.call(me.global_position) == run._skipped_name(), "%s: this place is called %s" % [id, run.area_of.call(me.global_position)])
	Game.debug_god_mode = false
	# A wipe starts the last fight again, at its door.
	me.lose_health(me.max_health * 5.0, "test")
	await _wait(4.0)
	_check(not me.is_dead and me.global_position.distance_to(run.entries[&"hrafnkel"]) < 3.0, "a wipe puts you back at the door")
	_check(not run.by_id[&"hrafnkel"].is_engaged, "and the boss is reset")
	# Deep water.
	me.global_position = Vector3(0, -13.8, 46)
	var before := me.health
	await _wait(3.0)
	_check(me.health < before, "deep water hurts (%.0f to %.0f)" % [before, me.health])
	print("%d failed" % bad)
	get_tree().quit(1 if bad > 0 else 0)


## D59: stand in the drains right under packs in the streets, close enough for their old senses.
## Nobody on another floor may join in.
func _floors() -> void:
	var start := me.global_position
	var map := WalkMap.of(level).get_navigation_map()
	var spots: Dictionary[Pack, Vector3] = {}
	for p: Pack in get_tree().get_nodes_in_group(&"packs"):
		for down: float in [8.0, 10.0, 12.0, 14.0]:
			var under := NavigationServer3D.map_get_closest_point(map, p.global_position + Vector3(0, -down, 0))
			if p.global_position.y - under.y > 6.0 and under.distance_to(p.global_position) < 13.0:
				spots[p] = under
				break
	_check(spots.size() >= 2, "%d packs have a floor below them" % spots.size())
	for p in spots:
		me.global_position = spots[p] + Vector3(0, 0.3, 0)
		await _wait(3.0)
		_check(not p.is_engaged(), "D59 %s doesn't notice you %.0f m below it" % [p.pack_name, p.global_position.y - spots[p].y])
	run._send_packs_home()
	me.global_position = start
	await _wait(0.5)


func _fighting() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in run.by_id:
		if run.by_id[id].is_engaged:
			out.append(id)
	return out


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _check(good: bool, what: String) -> void:
	print("%s %s" % ["ok  " if good else "FAIL", what])
	bad += 0 if good else 1
