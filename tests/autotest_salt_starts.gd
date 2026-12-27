extends Node
## All six starts of the Salt Court, with enemy groups for 1 to 5 players (SC14): the window opens one,
## the groups have the right size, the locks open, and you can walk from the start to the beach.
##   godot --headless --fixed-fps 60 --path . res://scenes/salt_court.tscn -- --autotest=salt_starts --start=ship

## The walks as they were before the city grew by GROW metres.
const TRIPS := {
	&"shingle": [Vector3(0, 0, 166), Vector3(0, 0, 134)],
	&"cave": [Vector3(50, 0, 159), Vector3(50, 0, 145), Vector3(40, 0, 133), Vector3(24, 0, 133), Vector3(14, 0, 133)],
	&"reef": [Vector3(0, 0, 238), Vector3(0, 0, 220), Vector3(0, 0, 200), Vector3(0, 0, 176), Vector3(0, 0, 166)],
	&"headland": [Vector3(0, 6, 238), Vector3(0, 6, 198), Vector3(0, 0, 174), Vector3(0, 0, 166)],
	&"ship": [Vector3(0, 3, 300), Vector3(-9, 3, 296), Vector3(-9, 3, 266), Vector3(0, 3, 260), Vector3(0, 0, 244), Vector3(0, 0, 220), Vector3(0, 0, 200), Vector3(0, 0, 166)],
	&"camp": [Vector3(0, 6, 296), Vector3(-9, 6, 280), Vector3(-9, 6, 258), Vector3(0, 6, 250), Vector3(0, 6, 238), Vector3(0, 6, 198), Vector3(0, 0, 174), Vector3(0, 0, 166)],
}

var bad: int = 0


func _ready() -> void:
	await _wait(0.6)
	var id := Game.forced_start
	for size: int in [1, 3, 5]:
		var w := StartWindow.show_in(get_tree())
		w.pick_size(size)
		w.go(id)
		await _wait(0.8)
		var level: Node = get_tree().current_scene
		var run := level.get(&"run") as SaltCourtRun
		_check(StringName(run.start["id"]) == id, "%s for %d: the right start" % [id, size])
		var least := 99
		var most := 0
		for s in run.sections:
			for p: Pack in s["packs"]:
				least = mini(least, p.members().size())
				most = maxi(most, p.members().size())
		_check(least >= mini(1 + size, 4) and most <= 3 + size, "%s for %d: groups of %d to %d" % [id, size, least, most])
		_check(Game.party_size == 1, "and you still count as one player")
	await _walk(id)
	print("%d failed" % bad)
	get_tree().quit(1 if bad > 0 else 0)


func _walk(id: StringName) -> void:
	var level := get_tree().current_scene
	var run := level.get(&"run") as SaltCourtRun
	var me := Net.local_player()
	var trip: Array = (TRIPS[id] as Array).map(func(p: Vector3) -> Vector3: return p + Vector3(0, 0, float(level.get(&"grown"))))
	_check(me.global_position.distance_to(trip[0]) < 5.0, "you arrive at %s" % me.global_position)
	if id != &"shingle":
		_check(run.area_of.call(me.global_position) == run.sections[0]["name"], "the place is called %s" % run.area_of.call(me.global_position))
	run.flooded = true
	for b in run.bosses:
		b.skip_boss()
	for p: Pack in get_tree().get_nodes_in_group(&"packs"):
		p.skip()
	for g: String in run.gates:
		(run.gates[g] as RouteGate).open()
	await _wait(3.0)
	Game.debug_god_mode = true
	for goal: Vector3 in trip:
		if not await level.call(&"_walk_to", goal):
			_check(false, "stuck on the way to %s at %s" % [goal, me.global_position])
			break
	_check(me.global_position.distance_to(trip[-1]) < 3.0, "you can walk from the start to the beach")
	_check(run.sections[run.current_section]["name"] == "Wreckers' Cove", "and that is Wreckers' Cove")


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _check(good: bool, what: String) -> void:
	print("%s %s" % ["ok  " if good else "FAIL", what])
	bad += 0 if good else 1
