class_name HarbourBrannoc
extends BossBase
## Brannoc in his shipyard in the Salt Court (specs/salt-court/brannoc.md, BR1 to BR15). He harpoons
## whole ships and drags them in. A ship is cover until a harpoon is in it: then he pulls it back, it
## tears apart, and its pieces fly over him and come down. This script decides; BrannocRoom draws
## ships, chains and pieces on every machine from what is in net_info. Places are seen from the room.
## The old fight in Old Saltgrave Barrow is Brannoc (brannoc.gd).

const CHAIN := preload("res://data/enemies/harpoon_chain.tres")
const HOOKED := &"chained"
const WARN := Color(1.0, 0.5, 0.3)
## Half a ship: along it and across it.
const HULL := Vector2(4.5, 1.6)
## How far behind a ship you still have cover.
const COVER_REACH := 4.0
## Where on a ship or in the air a piece begins to fly.
const PIECE_START := 1.6
## The number of the great ship among the harpooned ones.
const GREAT_SHIP := 0
## The old model is this much bigger here.
const GROWN := 1.35

## One ship on its way in. t runs from minus the cast to the end of the slide.
class Haul:
	var id: int
	var from: Vector3
	var to: Vector3
	var from_turn: float
	var t: float
	var hit: Array[Player] = []

	func way() -> Vector3:
		return (to - from).normalized()

	func last_turn() -> float:
		return atan2(from.x - to.x, from.z - to.z)

	## It swings round while he yanks it in, `slide` seconds long.
	func turn(slide: float) -> float:
		return lerp_angle(from_turn, last_turn(), clampf(t / slide * 2.0, 0.0, 1.0))

	func at(slide: float) -> Vector3:
		return from.lerp(to, ease(clampf(t / slide, 0.0, 1.0), 0.7))


## One torn piece in the air: a start, a speed, and gravity (BR8).
class Piece:
	var id: int
	var from: Vector3
	var speed: Vector3
	var gravity: float
	var t: float = 0.0

	func at(when: float) -> Vector3:
		return from + speed * when + Vector3(0, -0.5 * gravity * when * when, 0)

	## Seconds until it is back on the ground.
	func flight() -> float:
		return (speed.y + sqrt(speed.y * speed.y + 2.0 * gravity * from.y)) / gravity

	func lands() -> Vector3:
		var p := at(flight())
		return Vector3(p.x, 0, p.z)


var room: BrannocRoom
## Whole ships, on berths and in the yard: id to (x, turn, z).
var ships: Dictionary[int, Vector3] = {}
var hauls: Array[Haul] = []
## Ships with harpoons in them: id to seconds until he pulls.
var harpooned: Dictionary[int, float] = {}
var pieces: Array[Piece] = []
var breaking_yard: bool = false
## Falling pieces that hit someone (the Shipshape feat).
var pieces_hit: int = 0
var _next_id: int = 0
## Which ship stands on each berth, and how long an empty one has been empty.
var _on_berth: Array[int] = []
var _empty_for: Array[float] = []
## Hooked players: seconds left, and the link friends can break.
var _hooked: Dictionary[Player, float] = {}
var _links: Dictionary[Player, Enemy] = {}


func _make_model() -> CharacterModel:
	var art := ArtSlot.model("brannoc", body_color)
	if art != null:
		return art
	var old := BrannocModel.new().build(body_color)
	old.scale *= GROWN
	old.top *= GROWN
	return old


func net_info() -> Dictionary:
	return super.net_info().merged({"ships": ships.duplicate(), "harpooned": harpooned.keys(),
		"hauls": hauls.map(func(h: Haul) -> Array: return [h.id, h.from, h.to, h.from_turn]),
		"pieces": pieces.map(func(p: Piece) -> Array: return [p.id, p.from, p.speed, p.gravity])})


func apply_net_info(info: Dictionary) -> void:
	super.apply_net_info(info)
	ships.assign(info["ships"])
	harpooned.clear()
	for id: int in info["harpooned"]:
		harpooned[id] = 0.0
	var still: Array[Haul] = []
	for line: Array in info["hauls"]:
		var known := hauls.filter(func(h: Haul) -> bool: return h.id == line[0])
		still.append(known[0] if not known.is_empty() else _make_haul(line[0], line[1], line[2], line[3]))
	hauls = still
	var up: Array[Piece] = []
	for line: Array in info["pieces"]:
		var known := pieces.filter(func(p: Piece) -> bool: return p.id == line[0])
		up.append(known[0] if not known.is_empty() else _make_piece(line[0], line[1], line[2], line[3]))
	pieces = up


func phase_name() -> String:
	if breaking_yard:
		return "He tears at the great ship!"
	return "A harpooned ship is coming apart!" if not harpooned.is_empty() else "The shipyard"


# ---------------------------------------------------------------- the fight

func _start_timers() -> void:
	for id: StringName in [&"haul", &"volley", &"hullsmash", &"hook", &"shoulder", &"yard"]:
		timers[id] = roll("first_" + id)


func _due(id: StringName) -> bool:
	if timers[id] > 0.0:
		return false
	timers[id] = roll(id + "_gap")
	return true


## Ships and pieces move the same way on every machine; only the host decides what they hit.
func _process(delta: float) -> void:
	for h in hauls:
		h.t += delta
	for p in pieces:
		p.t += delta
	super._process(delta)


func _boss_tick(delta: float, p: Player) -> void:
	_move_ships()
	_drop_pieces()
	_pull_harpoons(delta)
	_fill_berths(delta)
	_tick_hooks(delta)
	if not breaking_yard and health <= max_health * f("yard_at"):
		breaking_yard = true
		phase = 2
		timers[&"yard"] = 0.0
		call_out("Brannoc sinks his harpoon into the great ship. He will tear down the whole yard!", WARN)
	if is_casting():
		return
	if breaking_yard and _due(&"yard"):
		_break_the_yard()
	elif _due(&"hullsmash"):
		_hullsmash(p)
	elif hauls.is_empty() and _due(&"haul"):
		_haul_home()
	elif _hooked.is_empty() and _due(&"volley"):
		_volley(p)
	elif harpooned.is_empty() and _hooked.is_empty() and _due(&"shoulder"):
		_over_the_shoulder(p)
	elif _hooked.is_empty() and _due(&"hook"):
		_line_and_catch()
	else:
		melee(delta, p, f("melee_damage"), f("melee_interval"))


## He stands still while he hauls, pulls or reels.
func _wants_to_move() -> bool:
	return hauls.is_empty() and _hooked.is_empty() and harpooned.is_empty()


func _here(n: Node3D) -> Vector3:
	return room.to_local(n.global_position)


func _flat_here(n: Node3D) -> Vector2:
	var p := _here(n)
	return Vector2(p.x, p.z)


# ---------------------------------------------------------------- BR1 Haul Home

func _haul_home() -> void:
	var who := party()
	who.shuffle()
	var from := _ships_on_berths()
	from.shuffle()
	for i in mini(int(f("haul_ships")), mini(who.size(), from.size())):
		var ship := ships[from[i]]
		var to := room.in_yard(_here(who[i]))
		ships.erase(from[i])
		hauls.append(_make_haul(from[i], Vector3(ship.x, 0, ship.z), to, ship.y))
	if hauls.is_empty():
		return
	call_out("Brannoc harpoons a ship and drags it in! Out of its way.", WARN)
	face_toward(room.to_global(hauls[0].from))
	pose_tell(&"undertow_sweep")
	start_cast("Haul Home", f("haul_cast"), false, func() -> void: pose_tell(&"undertow_sweep"))


func _ships_on_berths() -> Array[int]:
	return _on_berth.filter(func(id: int) -> bool: return ships.has(id) and not harpooned.has(id))


func _make_haul(id: int, from: Vector3, to: Vector3, turn: float) -> Haul:
	var h := Haul.new()
	h.id = id
	h.from = from
	h.to = to
	h.from_turn = turn
	h.t = -f("haul_cast")
	return h


func _move_ships() -> void:
	var slide := f("haul_slide")
	for h: Haul in hauls.duplicate():
		if h.t < 0.0:
			continue
		var at := h.at(slide)
		var turn := h.turn(slide)
		for m in party():
			if not h.hit.has(m) and _in_hull(_here(m), at, turn, f("haul_width") * 0.5 - HULL.y, 0.6):
				h.hit.append(m)
				m.take_damage(dmg(f("haul_damage")), &"physical", "Haul Home")
				m.knockback(room.to_global(at), f("haul_push"))
		for id: int in ships.keys():
			# Any part of the other ship.
			for along: float in [-HULL.x, 0.0, HULL.x]:
				if ships.has(id) and not _on_berth.has(id) and _in_hull(hull_point(ships[id], along), at, turn, HULL.y, 0.0):
					var struck := hull_point(ships[id], 0.0)
					break_ship(id)
					_throw_pieces(struck, h.way(), 0.0, int(f("crash_pieces")))
		if h.t >= slide:
			hauls.erase(h)
			ships[h.id] = Vector3(h.to.x, h.last_turn(), h.to.z)


## Is this place in a hull lying at `at`? Wider by `side` and longer by `ends`.
func _in_hull(p: Vector3, at: Vector3, turn: float, side: float, ends: float) -> bool:
	var q := Vector2(p.x - at.x, p.z - at.z).rotated(turn)
	return absf(q.x) <= HULL.y + side and absf(q.y) <= HULL.x + ends


## A point on a ship, `along` metres from its middle.
static func hull_point(w: Vector3, along: float) -> Vector3:
	return Vector3(w.x + sin(w.y) * along, 0, w.z + cos(w.y) * along)


func add_ship(x: float, z: float, turn: float) -> int:
	_next_id += 1
	ships[_next_id] = Vector3(x, turn, z)
	return _next_id


func break_ship(id: int) -> void:
	ships.erase(id)
	harpooned.erase(id)
	var berth := _on_berth.find(id)
	if berth >= 0:
		_on_berth[berth] = -1
		_empty_for[berth] = 0.0


## BR12: the crane sets a new ship on a berth that has been empty for a while.
func _fill_berths(delta: float) -> void:
	for i in _on_berth.size():
		if _on_berth[i] >= 0 and ships.has(_on_berth[i]) and ships[_on_berth[i]] == BrannocRoom.BERTHS[i]:
			continue
		if _on_berth[i] >= 0:
			# Hauled away.
			_on_berth[i] = -1
			_empty_for[i] = 0.0
		_empty_for[i] += delta
		if _empty_for[i] >= f("berth_refill"):
			var b := BrannocRoom.BERTHS[i]
			_on_berth[i] = add_ship(b.x, b.z, b.y)


# ---------------------------------------------------------------- BR3 Torn Apart, BR8 how pieces fly

## His harpoon is in this ship. In a moment he pulls.
func _harpoon_ship(id: int) -> void:
	if not harpooned.has(id):
		harpooned[id] = f("pull_after")


func _pull_harpoons(delta: float) -> void:
	for id: int in harpooned.keys():
		harpooned[id] -= delta
		if harpooned[id] > 0.0:
			continue
		var great := id == GREAT_SHIP
		if not great and not ships.has(id):
			harpooned.erase(id)
			continue
		var at := BrannocRoom.GREAT_AT if great else hull_point(ships[id], 0.0)
		var him := _here(self)
		var pull := (him - at).slide(Vector3.UP)
		# You hear and see it: both arms over his shoulder.
		pose_tell(&"undertow_sweep")
		var how_many := int(f("yard_pieces")) if great else int(f("shoulder_pieces" if _over_shoulder == id else "rip_pieces"))
		break_ship(id)
		_throw_pieces(at, pull.normalized(), pull.length(), how_many)


var _over_shoulder: int = -1


## Pieces of a ship at `at` fly the way he pulls, over him (`reach_him` metres away) and down beyond.
## Every third falls short, somewhere round the ship.
func _throw_pieces(at: Vector3, way: Vector3, reach_him: float, count: int) -> void:
	for i in count:
		var land := at + way * (reach_him + randf_range(5.0, 16.0)) + way.cross(Vector3.UP) * randf_range(-9.0, 9.0)
		if i % 3 == 2:
			land = at + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(3.5, 8.0)
		_throw_piece(at, land)


## A throw that comes down at `land`: gravity and the flight time give the speed.
func _throw_piece(at: Vector3, land: Vector3) -> void:
	var from := at + Vector3(randf_range(-1.0, 1.0), PIECE_START, randf_range(-1.0, 1.0))
	var to := room.in_yard(land, 1.5)
	var g := f("piece_gravity")
	var seconds := roll("piece_flight")
	var speed := Vector3((to.x - from.x) / seconds, 0.5 * g * seconds - from.y / seconds, (to.z - from.z) / seconds)
	_next_id += 1
	pieces.append(_make_piece(_next_id, from, speed, g))


func _make_piece(id: int, from: Vector3, speed: Vector3, gravity: float) -> Piece:
	var p := Piece.new()
	p.id = id
	p.from = from
	p.speed = speed
	p.gravity = gravity
	return p


func _drop_pieces() -> void:
	for p: Piece in pieces.duplicate():
		if p.t < p.flight():
			continue
		pieces.erase(p)
		for m in Party.within(get_tree(), room.to_global(p.lands()), f("piece_radius")):
			pieces_hit += 1
			event.emit(&"piece_hit", {})
			m.take_damage(dmg(f("piece_damage")), &"physical", "Falling timber")


# ---------------------------------------------------------------- BR6 Over the Shoulder, BR7 Break the Yard

## The ship that is most behind him, seen from the one he fights.
func _ship_behind(p: Player) -> int:
	var him := _here(self)
	var front := (_here(aim_target(p)) - him).slide(Vector3.UP).normalized()
	var best := -1
	var most := -INF
	for id in ships:
		if harpooned.has(id):
			continue
		var to := hull_point(ships[id], 0.0) - him
		var behind := -front.dot(to.normalized())
		if behind > most:
			most = behind
			best = id
	return best


func _over_the_shoulder(p: Player) -> void:
	var id := _ship_behind(p)
	if id < 0:
		return
	_over_shoulder = id
	face_toward(aim_target(p).global_position)
	call_out("Brannoc sets his harpoon in a ship behind him. Watch the sky!", WARN)
	harpooned[id] = f("shoulder_cast")
	pose_tell(&"windup_hullsmash", {"seconds": f("shoulder_cast")})
	start_cast("Over the Shoulder", f("shoulder_cast"), false, Callable())


func _break_the_yard() -> void:
	call_out("He tears at the great ship! Watch the sky!", WARN)
	harpooned[GREAT_SHIP] = f("yard_cast")
	pose_tell(&"windup_hullsmash", {"seconds": f("yard_cast")})
	start_cast("Break the Yard", f("yard_cast"), false, Callable())


# ---------------------------------------------------------------- BR2 Harpoon Volley

func _volley(p: Player) -> void:
	call_out("Harpoon Volley! Hide behind a whole ship.", WARN)
	face_toward(aim_target(p).global_position)
	pose_tell(&"windup_harpoon", {"seconds": f("volley_cast"), "target": aim_target(p)})
	start_cast("Harpoon Volley", f("volley_cast"), false, _throw_volley)


## Every wave needs its own ship: one with harpoons in it is about to go.
func _throw_volley() -> void:
	for wave in int(f("volley_waves")):
		if wave > 0:
			await get_tree().create_timer(f("volley_wave_gap")).timeout
			if is_dead or not is_engaged:
				return
			call_out("Another wave of harpoons!", WARN)
		_wave()


func _wave() -> void:
	var targets: Array[Vector3] = []
	var used: Array[int] = []
	var open: Array[Player] = []
	for m in party():
		var id := cover_of(m)
		if id == 0:
			open.append(m)
			targets.append(m.center())
		else:
			targets.append(room.to_global(hull_point(ships[id], 0.0)) + Vector3(0, 1.2, 0))
			if not used.has(id):
				used.append(id)
	while targets.size() < 7:
		targets.append(room.to_global(Vector3(randf_range(-18, 18), 0, randf_range(-16, 17))))
	pose_tell(&"throw_harpoons", {"targets": targets})
	for id in used:
		_harpoon_ship(id)
	if not used.is_empty():
		call_out("The harpoons stick in the ship. Get away from it, he is pulling them back!", Color(1.0, 0.85, 0.4))
	for m in open:
		m.take_damage(dmg(f("volley_damage")), &"physical", "Harpoon Volley")


## The whole ship between him and this player, or 0. You have to be close behind it.
## One with a harpoon in it no longer counts.
func cover_of(m: Player, reach_back: float = COVER_REACH) -> int:
	var him := _flat_here(self)
	var you := _flat_here(m)
	for id in ships:
		if harpooned.has(id):
			continue
		# The hull is as wide as HULL.y on both sides of this line.
		var a := hull_point(ships[id], HULL.y - HULL.x)
		var b := hull_point(ships[id], HULL.x - HULL.y)
		var near := Geometry2D.get_closest_points_between_segments(him, you, Vector2(a.x, a.z), Vector2(b.x, b.z))
		if near[0].distance_to(near[1]) <= HULL.y and Geometry2D.get_closest_point_to_segment(you, Vector2(a.x, a.z), Vector2(b.x, b.z)).distance_to(you) <= reach_back + HULL.y:
			return id
	return 0


# ---------------------------------------------------------------- BR4 Hullsmash

func _hullsmash(p: Player) -> void:
	face_toward(aim_target(p).global_position)
	var cast := f("hullsmash_cast")
	track(Telegraph.cone(get_parent(), global_position, forward(), f("hullsmash_range"), f("hullsmash_angle"), cast, _hullsmash_hit, data.shows_warning(&"hullsmash")))
	pose_tell(&"windup_hullsmash", {"seconds": cast})
	start_cast("Hullsmash", cast, false, Callable())


func _hullsmash_hit(t: Telegraph) -> void:
	pose_tell(&"slam", {"at": global_position + forward() * 5.0})
	hit_all_in(t, dmg(f("hullsmash_damage")), &"physical", "Hullsmash")
	for id: int in ships.keys():
		for along: float in [-HULL.x, 0.0, HULL.x]:
			if t.contains(room.to_global(hull_point(ships[id], along))):
				var at := hull_point(ships[id], 0.0)
				break_ship(id)
				_throw_pieces(at, room.global_basis.inverse() * forward(), 0.0, int(f("crash_pieces")))
				break


# ---------------------------------------------------------------- BR5 Line and Catch

func _line_and_catch() -> void:
	var who := party()
	who.shuffle()
	var picked := who.slice(0, int(f("hook_targets")))
	face_toward(picked[0].global_position)
	call_out("Brannoc takes aim with his chain.", WARN)
	pose_tell(&"windup_harpoon", {"seconds": f("hook_cast"), "target": picked[0]})
	start_cast("Line and Catch", f("hook_cast"), false, func() -> void: _hook(picked))


func _hook(picked: Array[Player]) -> void:
	var caught := picked.filter(func(m: Player) -> bool: return is_instance_valid(m) and not m.is_dead)
	pose_tell(&"throw_harpoons", {"targets": caught.map(func(m: Player) -> Vector3: return m.center())})
	for m: Player in caught:
		_hooked[m] = f("hook_seconds")
		m.auras.apply(HOOKED, f("hook_seconds"))
		# He swings you out on the chain first, so standing next to him is no instant catch.
		m.sweep((m.global_position - global_position).slide(Vector3.UP).normalized(), f("hook_fling"), f("hook_fling_seconds"))
		m.tell("HOOKED! Get a ship between you and him, the hook will catch in it.", WARN)
		if party().size() >= 3 and f("chain_can_be_cut") > 0.0:
			var link := spawn_add(CHAIN, (m.global_position + global_position) * 0.5)
			_links[m] = link
			link.died.connect(func(l: EnemyBase) -> void:
				if l.health <= 0.0:
					_unhook(m, "The chain is cut!"))
	if not _links.is_empty():
		call_out("A friend is hooked! Break the chain.", WARN)


func _tick_hooks(delta: float) -> void:
	for m: Player in _hooked.keys():
		if not is_instance_valid(m) or m.is_dead:
			_unhook(m, "")
			continue
		if _links.has(m) and is_instance_valid(_links[m]):
			_links[m].global_position = (m.global_position + global_position) * 0.5
		_hooked[m] -= delta
		# The hook catches in any ship on the line, however far off you are.
		var ship := cover_of(m, INF)
		if ship != 0:
			_harpoon_ship(ship)
			_unhook(m, "The hook catches in the ship. Get away from it!")
		elif _hooked[m] <= 0.0:
			_unhook(m, "The chain slips off.")
		elif _flat(m.global_position, global_position) <= reach and _hooked[m] < f("hook_seconds") - f("hook_fling_seconds") - 0.4:
			_unhook(m, "Brannoc lands his catch!")
			m.take_damage(dmg(f("hook_damage")), &"physical", "Line and Catch")
			m.stun(f("hook_stun"), "Caught")


func _unhook(m: Variant, text: String) -> void:
	if not _hooked.erase(m):
		return
	if is_instance_valid(m):
		(m as Player).auras.remove(HOOKED)
	var link: Variant = _links.get(m)
	_links.erase(m)
	if is_instance_valid(link):
		(link as Enemy).queue_free()
	if text != "":
		call_out(text, Color(0.8, 0.9, 1.0))


# ---------------------------------------------------------------- the room's edges

func _hold_in_arena(p: Player) -> void:
	if not p.flying:
		room.hold(p)


func _die() -> void:
	_let_go()
	super._die()


func skip_boss() -> void:
	_let_go()
	super.skip_boss()


func _let_go() -> void:
	for m: Variant in _hooked.keys():
		_unhook(m, "")
	hauls.clear()
	harpooned.clear()
	pieces.clear()


## BR14: every berth is full, and two whole ships lie in the yard.
func _on_reset() -> void:
	_let_go()
	breaking_yard = false
	pieces_hit = 0
	ships.clear()
	_on_berth.clear()
	_empty_for.clear()
	for b in BrannocRoom.BERTHS:
		_on_berth.append(add_ship(b.x, b.z, b.y))
		_empty_for.append(0.0)
	for w in BrannocRoom.FIRST_SHIPS:
		add_ship(w.x, w.z, w.y)
