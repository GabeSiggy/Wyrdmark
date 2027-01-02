class_name Pack
extends Node3D
## A trash pack: a fixed core plus extra members for each player beyond the first
## (dungeon spec "Pack sizes"). Pulling one member pulls the whole pack. An idle pack also joins
## a fight close by (D58), so where you fight matters. A pack that loses you goes home (D61).

signal cleared(pack: Pack)

@export var pack_name: String = "Pack"
@export var core: Array[StringName] = []
## Added one at a time for each extra player.
@export var extras: Array[StringName] = []

## The way the pack stands in a line. Along the route on a narrow deck, across it everywhere else.
@export var line_axis: Vector3 = Vector3.RIGHT
## Metres between two members in the line.
@export var line_gap: float = 3.0
## Bigger packs than this stand in two lines.
const LINE_LENGTH := 5

## Patrol (dungeon spec D37): a loop of points the pack walks while idle. Empty = it stands still.
@export var patrol_points: Array[Vector3] = []
@export var patrol_speed: float = 2.0

## The closed room this pack lives in (x and z), and a clear spot outside each doorway. Enemies walk
## straight at you, so without these they would push against the wall (dungeon spec D49).
var room: Rect2 = Rect2()
var doorways: Array[Vector3] = []

var _members: Array[EnemyBase] = []
var _patrol_index: int = 0
var is_cleared: bool = false
## Seconds between two looks at fights nearby, and at whether the chase still makes sense.
const LOOK_EVERY := 0.25
var _look_timer: float = 0.0
var _radius: float = 10.0
var _height: float = 4.0
## Seconds since any member saw a player or was hit.
var _lost_for: float = 0.0
@onready var _tuning := load("res://data/tuning/combat_tuning.tres") as CombatTuning


## Puts a pack in the level.
static func place(parent: Node, p_name: String, at: Vector3, p_core: Array[StringName], p_extras: Array[StringName] = [], axis: Vector3 = Vector3.RIGHT, gap: float = 3.0) -> Pack:
	var p := Pack.new()
	p.pack_name = p_name
	p.core = p_core
	p.extras = p_extras
	p.line_axis = axis
	p.line_gap = gap
	p.position = at
	parent.add_child(p)
	return p


## D37: a patrolling pack that walks a loop and starts at a random point on it. Patrols aren't
## part of an area's clear (gates don't wait for them).
static func place_patrol(parent: Node, p_name: String, points: Array[Vector3], members_: Array[StringName]) -> Pack:
	var p := place(parent, p_name, points[0], members_)
	# Points are seen from the parent, like every other place in a level.
	for i in points.size():
		p.patrol_points.append(_seen_from(parent, points[i]))
	p.start_patrol_at_random_point()
	return p


func _ready() -> void:
	add_to_group(&"packs")
	var dd := Game.dungeon_data()
	if dd == null:
		# An open zone has no dungeon data of its own: its packs behave like Saltgrave's.
		dd = load("res://data/dungeons/saltgrave/dungeon.tres") as DungeonData
	if dd != null:
		_radius = dd.join_radius
		_height = dd.join_height
	# Same seed on every machine in a party, so friends see the same members as the host.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([Game.level_seed, get_tree().get_nodes_in_group(&"packs").size()])
	var base: Array[StringName] = core.duplicate()
	for i in clampi(Game.group_size() - 1, 0, extras.size()):
		base.append(extras[i])
	# D34: members may swap for another enemy of their family, so pulls differ run to run.
	var ids := base
	var jitter := 0.0
	var turn := 0.0
	if dd != null:
		var rolls: Array[float] = []
		for i in base.size() * 2:
			rolls.append(rng.randf())
		ids = PackRoll.roll_members(base, dd.member_swaps, dd.member_swap_chance, rolls)
		jitter = dd.spawn_jitter_metres
		turn = dd.spawn_jitter_degrees
	# Reproducible two-rank fixture. All health, AI and attacks use the street rules.
	var args := OS.get_cmdline_user_args()
	var trial := pack_name == "The Streets 8" and SaveFile.is_test_run() and not Net.is_online() \
		and Game.group_size() == 1 and "--storm-gear" in args and "--street-trial" in args \
		and ("--autotest=storm_pack" in args or "--storm-crowd" in args)
	if trial:
		ids = []
		for j in 10:
			ids.append(&"ebbwalker_tidecaller" if j in [6, 8] else &"ebbwalker_raider")
		if "--storm-heavies" in args:
			ids.append(&"drowned_huscarl")
			ids.append(&"drowned_huscarl")
			if "--street-specialists" in args:
				ids.append(&"ebbwalker_harpooner")
				ids.append(&"rotbelly")
				ids.append(&"bellringer")
		line_axis = Vector3(-0.39, 0, 0.92).normalized()
	var n := ids.size()
	for i in n:
		var d := load("res://data/enemies/%s.tres" % ids[i]) as EnemyData
		assert(d != null, "Missing enemy " + str(ids[i]))
		if trial and i == 12:
			d = d.duplicate()
			d.brain = &"street_specialist"
		var e := Enemy.from_data(d, true)
		e.pack = self
		var in_line := mini(n, LINE_LENGTH) if i < LINE_LENGTH else n - LINE_LENGTH
		var back := line_axis.cross(Vector3.UP).abs()
		var offset := line_axis * ((i % LINE_LENGTH - (in_line - 1) * 0.5) * line_gap) + back * ((i % 2) * 2.0 - (i / LINE_LENGTH) * 3.0)
		# D35: a small random nudge and turn.
		offset += Vector3(rng.randf_range(-jitter, jitter), 0, rng.randf_range(-jitter, jitter))
		if trial:
			offset = line_axis * ((i % 5 - 2) * 1.38) + Vector3(0.92, 0, 0.39) * (1.65 if i < 5 else -0.3)
		if trial and i >= 10:
			offset = line_axis * (-2.3 if i == 10 else 2.3) - Vector3(0.92, 0, 0.39) * 2.15
		if trial and i >= 12:
			var flank := [-3.8, 0.0, 3.8]
			offset = line_axis * float(flank[i-12]) + Vector3(0.92, 0, 0.39) * (3.3 if i == 13 else -1.6)
		add_child(e)
		e.global_position = global_position + offset
		e.spawn_position = e.global_position
		e.face_toward(e.global_position + Vector3(0, 0, 10).rotated(Vector3.UP, deg_to_rad(rng.randf_range(-turn, turn))))
		e.aggroed.connect(_on_member_aggro)
		e.died.connect(_on_member_died)
		_members.append(e)


func _process(delta: float) -> void:
	_patrol(delta)
	_look_timer -= delta
	# This is world logic: only the host (or solo) runs it.
	if not Net.is_authority() or _look_timer > 0.0 or is_cleared:
		return
	_look_timer = LOOK_EVERY
	if is_engaged():
		if _gives_up():
			go_home()
	elif not is_going_home() and is_near_a_fight():
		Game.log_text("%s joins the fight!" % pack_name)
		print("joins: %s at t=%.1f" % [pack_name, Game.time])
		_on_member_aggro()


## D61: nobody in sight and no hits taken for a while, or too far from home.
func _gives_up() -> bool:
	_lost_for += LOOK_EVERY
	for m: Enemy in _members:
		if m.is_dead or not m.in_combat:
			continue
		if m.global_position.distance_to(m.spawn_position) > _tuning.leash_metres:
			return true
		var target := m.attack_target()
		if target != null and m.sees(target):
			_lost_for = 0.0
	return _lost_for >= _tuning.lose_sight_seconds


## A member was hit: the fight is still on.
func was_hit() -> void:
	_lost_for = 0.0


## The whole pack stops fighting and walks back to where it stood.
func go_home() -> void:
	Game.log_text("%s gives up and goes home." % pack_name)
	for m: Enemy in _members:
		if not m.is_dead:
			m.go_home()


func is_going_home() -> bool:
	for m: Enemy in _members:
		if not m.is_dead and m.is_going_home():
			return true
	return false


func live_in(p_room: Rect2, p_doorways: Array[Vector3]) -> void:
	var shift := _seen_from(get_parent(), Vector3.ZERO)
	room = Rect2(p_room.position + Vector2(shift.x, shift.z), p_room.size)
	doorways.clear()
	for door in p_doorways:
		doorways.append(door + shift)


## A place given from the parent's middle, in the world. Parents are moved, never turned.
static func _seen_from(parent: Node, at: Vector3) -> Vector3:
	return at + (parent as Node3D).global_position if parent is Node3D else at


## Where a member at `from` should walk to reach `goal`: the best doorway if the room's wall is
## between them, or else straight there.
func way_to(from: Vector3, goal: Vector3) -> Vector3:
	if doorways.is_empty():
		return goal
	var goal_inside := room.has_point(Vector2(goal.x, goal.z))
	var from_inside := room.has_point(Vector2(from.x, from.z))
	var best := doorways[0]
	for door in doorways:
		if from.distance_to(door) + door.distance_to(goal) < from.distance_to(best) + best.distance_to(goal):
			best = door
	if from_inside and not goal_inside:
		return best
	# Between the wall and the doorway point: finish going through before turning.
	var out := Vector2(best.x, best.z)
	var here := Vector2(from.x, from.z)
	var sill := out.clamp(room.position, room.end)
	var along := Geometry2D.get_closest_point_to_segment(here, sill, out)
	var passing := here.distance_to(along) < 1.5
	if goal_inside and not from_inside:
		return goal if passing else best
	if not goal_inside and not from_inside and passing and along.distance_to(out) > 0.8:
		return best
	return goal


## D37: walk the loop while idle. Members ride along (they are children of the pack), and their
## reset point moves with them so a reset puts them back on the path.
func _patrol(delta: float) -> void:
	if patrol_points.size() < 2 or is_cleared or is_engaged() or is_going_home():
		return
	var goal := patrol_points[_patrol_index]
	var to := goal - global_position
	to.y = 0.0
	if to.length() < 0.3:
		_patrol_index = (_patrol_index + 1) % patrol_points.size()
		return
	var step := to.normalized() * minf(patrol_speed * delta, to.length())
	global_position += step
	for m in _members:
		if not m.is_dead:
			m.spawn_position += step
			m.face_toward(m.global_position + step * 10.0)


## D37: start somewhere random on the loop, so the patrol's timing differs every run.
func start_patrol_at_random_point() -> void:
	if patrol_points.size() < 2:
		return
	var i := randi() % patrol_points.size()
	var j := (i + 1) % patrol_points.size()
	var start := patrol_points[i].lerp(patrol_points[j], randf())
	var shift := Vector3(start.x, global_position.y, start.z) - global_position
	global_position += shift
	for m in _members:
		m.spawn_position += shift
	_patrol_index = j


func is_engaged() -> bool:
	for m in _members:
		if not m.is_dead and m.in_combat:
			return true
	return false


## True when an enemy from another pack is fighting close to any member, with nothing solid between (D58).
func is_near_a_fight() -> bool:
	for other in get_tree().get_nodes_in_group(&"packs"):
		if other == self or not (other as Pack).is_engaged():
			continue
		for e: EnemyBase in (other as Pack).members():
			if e.is_dead or not e.in_combat:
				continue
			for m in _members:
				if m.is_dead:
					continue
				if Closeness.is_close(m.global_position, e.global_position, _radius, _height) and m.sees(e):
					return true
	return false


func members() -> Array[EnemyBase]:
	return _members


func _on_member_aggro() -> void:
	_lost_for = 0.0
	for m in _members:
		if not m.is_dead:
			(m as Enemy).engage()


func _on_member_died(_e: EnemyBase) -> void:
	for m in _members:
		if not m.is_dead:
			return
	if not is_cleared:
		is_cleared = true
		cleared.emit(self)


func reset_pack() -> void:
	for m in _members:
		m.reset_enemy()


## Everyone who fell stands up again, at home (admin panel).
func bring_back() -> void:
	is_cleared = false
	for m in _members:
		m.rise_again()


## Developer skip: remove the pack without a fight.
func skip() -> void:
	for m in _members:
		if not m.is_dead:
			m.is_dead = true
			m.visible = false
			m.collision_layer = 0
			m.process_mode = Node.PROCESS_MODE_DISABLED
	if not is_cleared:
		is_cleared = true
		cleared.emit(self)


## The same pack owns the new enemies, including aggro, leash and clear accounting.
func answer_bell(caller: Enemy) -> void:
	var share := caller.max_health / caller.data.max_health
	for side in [-1, 1]:
		var unit := Enemy.from_data(preload("res://data/enemies/ebbwalker_raider.tres"), true)
		unit.max_health = unit.data.max_health * share
		unit.pack = self
		add_child(unit)
		unit.global_position = global_position + line_axis * side * 1.2
		unit.spawn_position = unit.global_position
		unit.aggroed.connect(_on_member_aggro)
		unit.died.connect(_on_member_died)
		_members.append(unit)
		unit.engage()
		Fx.spray(self, unit.center(), Color("83dddd"), 14)
