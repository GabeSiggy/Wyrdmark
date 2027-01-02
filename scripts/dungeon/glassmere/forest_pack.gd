class_name ForestPack
extends Pack
## A pack on uneven ground that is busy with something when you find it (living-forest.md).

## forest.ground_at(x, z) and forest.edge_at(x, z): below 0 is open floor.
var ground: Callable
var edge: Callable
var asleep: bool = false
var watch_metres: float = 45.0


func _ready() -> void:
	super._ready()
	# Never in a row: the first in the middle, the others round it, all on open floor.
	var n := _members.size()
	for i in n:
		var e := _members[i] as ForestEnemy
		var a := i * 2.4 + global_position.x
		var far := 0.0 if n == 1 else (1.1 + 0.25 * i if asleep else 1.9 + 0.55 * i)
		var at := global_position + Vector3(cos(a), 0, sin(a)) * far
		for k in 8:
			if edge.call(at.x, at.z) < -0.9:
				break
			at = at.lerp(global_position, 0.25)
		at.y = ground.call(at.x, at.z) + 0.05
		e.global_position = at
		e.spawn_position = at
		e.rotation.y = a * 1.7
		e.asleep = asleep
		e.look().asleep = asleep
		e.watch_metres = watch_metres


func _patrol(delta: float) -> void:
	super._patrol(delta)
	if patrol_points.size() < 2 or is_engaged():
		return
	for m in _members:
		if not m.is_dead and not m.in_combat and not (m as Enemy).is_going_home():
			var y: float = ground.call(m.global_position.x, m.global_position.z) + 0.05
			m.global_position.y = y
			m.spawn_position.y = y
