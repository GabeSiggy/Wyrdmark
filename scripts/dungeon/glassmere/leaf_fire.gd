class_name LeafFire
extends Node3D
## Fire that runs along dry leaves (living-forest.md LF18). Each spot warns, burns, and lights its
## neighbours until the fire is big enough. It hurts both sides. Ask `leafy` where it can go: the level
## puts a node with is_leafy(point) and ground_at(x, z) in the group "forest_ground".
## Not sent to friends' machines yet: the rough forest is solo.

const GROUND := &"forest_ground"
const FIRES := &"leaf_fires"
var life: ForestLife
## Where it is or was, in metres from here.
var spots: Array[Vector3] = []
var _burning: Array[Dictionary] = []


static func start(parent: Node, at: Vector3, p_life: ForestLife) -> LeafFire:
	var f := LeafFire.new()
	f.life = p_life
	f.add_to_group(FIRES)
	parent.add_child(f)
	f.global_position = at
	f._light(at)
	return f


## Spots a fire at `from` can still run to, out of six around it.
static func next_spots(from: Vector3, taken: Array[Vector3], step: float, leafy: Callable) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for i in 6:
		var a := TAU * i / 6.0 + from.x
		var at := from + Vector3(cos(a), 0, sin(a)) * step
		var free := true
		for t in taken:
			if Vector2(t.x - at.x, t.z - at.z).length() < step * 0.85:
				free = false
		if free and leafy.call(at):
			found.append(at)
	return found


func _leafy(at: Vector3) -> bool:
	var ground := get_tree().get_first_node_in_group(GROUND)
	return ground == null or ground.call(&"is_leafy", at)


func _light(at: Vector3) -> void:
	var ground := get_tree().get_first_node_in_group(GROUND)
	if ground != null:
		at.y = ground.call(&"ground_at", at.x, at.z)
	spots.append(at)
	Telegraph.circle(self, at, life.fire_radius, life.fire_warning_seconds, _burn.bind(at))


func _burn(_t: Telegraph, at: Vector3) -> void:
	var s := Sculpt.new(spots.size())
	for i in 5:
		var a := i * 2.4
		s.fire(Vector3(cos(a), 0, sin(a)) * life.fire_radius * 0.3 * sqrt(i), s.rng.randf_range(0.7, 1.25), Color(1.0, 0.45, 0.12))
	s.stuff = Sculpt.Stuff.PEAT
	s.ball(Vector3(life.fire_radius, 0.05, life.fire_radius), Vector3.ZERO, Color("15100c"), 0.1, 2)
	var shown := s.commit(self)
	shown.global_position = at
	_burning.append({"at": at, "left": life.fire_seconds, "tick": 0.0, "run": life.fire_spread_seconds, "node": shown})


func _process(delta: float) -> void:
	for b in _burning.duplicate():
		b.left -= delta
		b.tick -= delta
		b.run -= delta
		if b.tick <= 0.0:
			b.tick = 1.0
			_hurt(b.at)
		if b.run <= 0.0:
			b.run = INF
			for next in next_spots(b.at, spots, life.fire_radius * 1.5, _leafy).slice(0, 2):
				if spots.size() < life.fire_most_spots:
					_light(next)
		if b.left <= 0.0:
			(b.node as Node).queue_free()
			_burning.erase(b)
	if _burning.is_empty() and get_child_count() == 0:
		queue_free()


func _hurt(at: Vector3) -> void:
	for p in Party.within(get_tree(), at, life.fire_radius):
		if absf(p.global_position.y - at.y) < 2.0:
			p.take_damage(life.fire_damage * Game.enemy_damage_scale(), &"fire", "Burning leaves")
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as EnemyBase
		if e != null and not e.is_dead and not e.is_boss and e.global_position.distance_to(at) < life.fire_radius + 0.4:
			# What is made of cinders doesn't mind.
			if not (e is ForestEnemy and (e as ForestEnemy).data.habit == &"ember"):
				e.take_hit(HitInfo.make(life.fire_enemy_damage, &"fire", &"leaf_fire", "Burning leaves"))
