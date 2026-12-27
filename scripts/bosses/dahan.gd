class_name Dahan
extends BossBase
## Dahan, who opened the gates (specs/salt-court/new-bosses.md). He leaps from roof to roof and the one
## behind him goes under. The roofs, planks, sea and the Raftman are DahanRoom: it draws what this script
## decides, and handles falling in on each player's own machine.

const LOOK := preload("res://data/enemies/dahan_stand_in.tres")
const WALL := preload("res://data/enemies/water_wall.tres")
const LAST := 3
## Behind his wall of water almost nothing reaches him. When it breaks he is open for a while.
const BEHIND_WATER := &"behind_water"
const OPEN := &"open"
const SEA := Color(0.55, 0.9, 1.0)

var room: DahanRoom
## Which roof he is on, 0 to LAST.
var deck: int = 0
## Seconds until each roof goes under: INF = it stands, 0 = gone.
var sinks_in: Array[float] = [INF, INF, INF, INF]
## Planks he has cut: [from roof, which of the two].
var cut_planks: Array[Vector2i] = []
## The plank he is chopping at now, or (-1, -1).
var chopping := Vector2i(-1, -1)
## The next wave: the way it runs (seen from the room) and seconds until it lands. 0 = none.
var swell_way := Vector3.ZERO
var swell_left: float = 0.0
var ropes: int = 0
var _leap_from: Vector3
var _leap_to: Vector3
var _leap_time: float = -1.0
var _on_roof: float = 0.0
var _cut_done: bool = false
var _wall: Enemy = null
## Drowned players a rope is on its way to: seconds left.
var _pulling: Dictionary[Player, float] = {}
var _anyone_wet: bool = false


func _make_model() -> CharacterModel:
	var art := ArtSlot.model("dahan", body_color)
	return art if art != null else RealTrashModel.new().build(LOOK)


func net_info() -> Dictionary:
	var sinking: Array[int] = []
	for s in sinks_in:
		sinking.append(-1 if is_inf(s) else ceili(s))
	return super.net_info().merged({"deck": deck, "sinks": sinking, "cut": cut_planks.duplicate(), "chopping": chopping,
		"swell": swell_way, "swell_left": ceili(swell_left), "ropes": ropes})


func apply_net_info(info: Dictionary) -> void:
	super.apply_net_info(info)
	deck = info["deck"]
	for i in sinks_in.size():
		var s: int = info["sinks"][i]
		# Count down smoothly here, and only follow the host when that drifts.
		if s < 0:
			sinks_in[i] = INF
		elif is_inf(sinks_in[i]) or absf(sinks_in[i] - s) > 1.2 or s == 0:
			sinks_in[i] = s
	cut_planks.assign(info["cut"])
	chopping = info["chopping"]
	swell_way = info["swell"]
	if absf(swell_left - info["swell_left"]) > 1.2 or info["swell_left"] == 0:
		swell_left = info["swell_left"]
	ropes = info["ropes"]


func phase_name() -> String:
	var parts: Array[String] = ["Roof %d of 4" % (deck + 1)]
	for i in sinks_in.size():
		if not is_inf(sinks_in[i]) and sinks_in[i] > 0.0:
			parts.append("roof %d goes under in %d" % [i + 1, ceili(sinks_in[i])])
	parts.append("Raftman's ropes: %d" % ropes)
	return "   ".join(parts)


func is_leaping() -> bool:
	return _leap_time >= 0.0


# ---------------------------------------------------------------- the fight

func _start_timers() -> void:
	ropes = int(f("ropes")) if room.raftman_is_here() else 0
	_on_roof = 0.0
	for id: StringName in [&"hook", &"chain", &"swell", &"shut"]:
		timers[id] = data.roll("first_" + id, Game.party_size)
	timers[&"cut"] = data.roll("cut_after", Game.party_size)


func _due(id: StringName) -> bool:
	if timers[id] > 0.0:
		return false
	timers[id] = data.roll(id + "_gap", Game.party_size)
	return true


func _boss_tick(delta: float, p: Player) -> void:
	_on_roof += delta
	if is_leaping() or auras.has(OPEN):
		return
	if deck > 0 and swell_left <= 0.0 and _due(&"swell"):
		_raise_swell()
	if is_casting():
		return
	if deck < LAST and _on_roof > f("least_on_roof") and health <= max_health * f("leap_at_%d" % (deck + 1)):
		_leap()
		return
	if deck == LAST:
		if _due(&"shut"):
			_shut_it()
			return
	elif not _cut_done and timers[&"cut"] <= 0.0:
		_cut_the_plank()
		return
	if _due(&"hook"):
		_gate_hook()
		return
	if _due(&"chain"):
		pose_tell(&"windup_special", {"clip": "chain_sweep", "seconds": f("chain_cast")})
		start_cast("Chain Sweep", f("chain_cast"), false, _chain_sweep)
		return
	melee(delta, p, f("melee_damage"), f("melee_interval"))


## The members who are up on the roofs, not down in the water.
func dry(list: Array[Player]) -> Array[Player]:
	return list.filter(func(m: Player) -> bool: return room.to_local(m.global_position).y > -1.5)


func _hit(m: Player, damage: String, school: StringName, source: String) -> void:
	m.take_damage(dmg(f(damage)), school, source)


# ---------------------------------------------------------------- Gate Hook

func _gate_hook() -> void:
	# Someone on another roof first: that is the free ride across.
	var away := dry(party()).filter(func(m: Player) -> bool: return room.deck_at(m.global_position) != deck)
	var who := random_member(away)
	if who == null:
		return
	face_toward(who.global_position)
	var way := who.global_position - global_position
	pose_tell(&"windup_special", {"clip": "gate_hook", "seconds": f("hook_cast")})
	track(Telegraph.line(get_parent(), global_position + Vector3(0, 0.05, 0), way, f("hook_length"), f("hook_width"), f("hook_cast"), _hook_lands))
	start_cast("Gate Hook", f("hook_cast"), false, Callable())


## Only the first in line is caught.
func _hook_lands(t: Telegraph) -> void:
	pose_tell(&"release_special", {"clip": "gate_hook"})
	var way := -t.global_basis.z
	var tip := t.global_position + way * f("hook_length")
	var caught := dry(Party.in_telegraph(get_tree(), t))
	caught.sort_custom(func(a: Player, b: Player) -> bool: return _flat(a.global_position, global_position) < _flat(b.global_position, global_position))
	if not caught.is_empty():
		tip = caught[0].center()
		_hit(caught[0], "hook_damage", &"physical", "Gate Hook")
		caught[0].haul(global_position + way * 2.6)
	# The finished hook is made for the full length, so it is squeezed to end at whoever it caught.
	var reached := _flat(tip, global_position) / f("hook_length")
	if not ArtSlot.effect(get_parent(), "hook_line", global_position, atan2(-way.x, -way.z), Vector3(1, 1, maxf(reached, 0.05))):
		Fx.streak(get_parent(), center(), tip, Color(0.75, 0.8, 0.85), 0.16, 0.45)


# ---------------------------------------------------------------- Chain Sweep

func _chain_sweep() -> void:
	pose_tell(&"release_special", {"clip": "chain_sweep"})
	if not ArtSlot.effect(get_parent(), "chain_ring", global_position, global_rotation.y):
		Fx.ring(get_parent(), global_position + Vector3(0, 0.6, 0), Color(0.8, 0.85, 0.9), f("chain_to"), 0.35)
	for m in dry(party()):
		var d := _flat(m.global_position, global_position)
		if d >= f("chain_from") and d <= f("chain_to"):
			_hit(m, "chain_damage", &"physical", "Chain Sweep")


# ---------------------------------------------------------------- Leap

func _leap() -> void:
	var next := deck + 1
	_leap_from = global_position
	_leap_to = room.landing(next)
	_leap_time = 0.0
	face_toward(_leap_to)
	pose_tell(&"windup_special", {"clip": "leap", "seconds": f("leap_seconds")})
	if int(f("leap_takes")) > 0:
		var near := dry(party())
		if not near.is_empty():
			var who: Player = near.pick_random()
			who.haul(_leap_to + (_leap_to - _leap_from).normalized() * 2.5)
			who.tell("Dahan takes you with him! Hold on until the others cross.", Color(1.0, 0.6, 0.3))
	call_out("Dahan leaps! Cross a plank, this roof is going under.", SEA)


func _land() -> void:
	pose_tell(&"release_special", {"clip": "leap"})
	_leap_time = -1.0
	global_position = _leap_to
	velocity = Vector3.ZERO
	Fx.disc(get_parent(), global_position + Vector3(0, 0.1, 0), 5.0, Color(0.7, 0.75, 0.8), 0.5)
	sinks_in[deck] = f("sink_seconds")
	deck += 1
	phase = deck + 1
	_on_roof = 0.0
	_cut_done = false
	timers[&"cut"] = data.roll("cut_after", Game.party_size)
	timers[&"shut"] = data.roll("first_shut", Game.party_size)
	if deck == 1:
		timers[&"swell"] = data.roll("first_swell", Game.party_size)


func _physics_process(delta: float) -> void:
	if is_puppet() or is_dead:
		super._physics_process(delta)
		return
	if is_leaping():
		_leap_time += delta
		var t := clampf(_leap_time / f("leap_seconds"), 0.0, 1.0)
		global_position = _leap_from.lerp(_leap_to, t) + Vector3(0, sin(t * PI) * f("leap_height"), 0)
		if t >= 1.0:
			_land()
		return
	super._physics_process(delta)
	# Nothing pushes him off, and he never follows anyone over the edge.
	global_position = room.keep_on(deck, global_position, body_radius + 0.4)


func desired_velocity() -> Vector3:
	if not is_engaged or is_casting() or is_leaping() or auras.has(OPEN):
		return Vector3.ZERO
	var p := attack_target()
	if p == null or _flat(p.global_position, global_position) <= reach * 0.9:
		return Vector3.ZERO
	var to := room.keep_on(deck, p.global_position, body_radius + 0.5) - global_position
	to.y = 0.0
	return to.normalized() * move_speed if to.length() > 0.4 else Vector3.ZERO


# ---------------------------------------------------------------- Cut the Plank

func _cut_the_plank() -> void:
	_cut_done = true
	chopping = Vector2i(deck, randi() % 2)
	face_toward(room.plank_middle(chopping))
	Fx.streak(get_parent(), center(), room.plank_middle(chopping), Color(0.75, 0.8, 0.85), 0.16, 0.6)
	pose_tell(&"windup_special", {"clip": "cut_plank", "seconds": f("cut_cast")})
	call_out("Dahan hooks a plank and cuts at it! Interrupt him.", Color(1.0, 0.7, 0.4))
	start_cast("Cut the Plank", f("cut_cast"), true, func() -> void:
		cut_planks.append(chopping)
		chopping = Vector2i(-1, -1)
		pose_tell(&"release_special", {"clip": "cut_plank"}))


func interrupt() -> bool:
	var stopped := super.interrupt()
	if stopped and not is_puppet():
		chopping = Vector2i(-1, -1)
		pose_tell(&"cancel")
	return stopped


# ---------------------------------------------------------------- Swell

## The wave takes the whole roof he is on and runs one way, never the same way twice in a row.
func _raise_swell() -> void:
	var ways: Array[Vector3] = [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]
	ways.erase(swell_way)
	swell_way = ways.pick_random()
	swell_left = f("swell_warning")
	call_out("A swell! Get to the side the water comes from.", SEA)


func _swell_lands() -> void:
	var way := room.global_basis * swell_way
	# Made for the short way across a roof. The long way needs it turned and stretched to fit.
	var sideways := swell_way.x != 0.0
	var half := (room.DECK.x if sideways else room.DECK.y) * 0.5
	var fit := Vector3(room.DECK.y / room.DECK.x, 1, room.DECK.x / room.DECK.y) if sideways else Vector3.ONE
	if not ArtSlot.effect(get_parent(), "sea_wave", room.to_global(room.DECKS[deck] - swell_way * half), atan2(-way.x, -way.z), fit):
		Fx.wave(get_parent(), room.to_global(room.DECKS[deck] - swell_way * 9.0), way, 20.0, 9.0, 1.1)
	for m in dry(party()):
		if room.deck_at(m.global_position) != deck:
			continue
		m.apply_soaked(15.0)
		_hit(m, "swell_damage", &"water", "Swell")
		m.sweep(room.global_basis * swell_way, f("swell_metres"), f("swell_seconds"))


# ---------------------------------------------------------------- Shut It

func _shut_it() -> void:
	face_toward(room.global_position)
	auras.apply(BEHIND_WATER, f("shut_cast") + 0.5)
	_wall = spawn_add(WALL, room.keep_on(deck, global_position + forward() * 3.0, 1.0))
	_wall.died.connect(func(w: EnemyBase) -> void:
		if w.health <= 0.0 and not is_dead:
			_wall_breaks())
	pose_tell(&"windup_special", {"clip": "shut_it", "seconds": f("shut_cast")})
	call_out("Dahan pulls at the gate behind a wall of water. Break the wall!", SEA)
	start_cast("Shut It", f("shut_cast"), false, _sea_throws_him_back)


func _wall_breaks() -> void:
	cancel_cast()
	pose_tell(&"cancel")
	auras.remove(BEHIND_WATER)
	auras.apply(OPEN, f("open_seconds"))
	call_out("The wall breaks! Dahan is open, hit him now.", Color(0.7, 1.0, 0.7))


func _sea_throws_him_back() -> void:
	pose_tell(&"release_special", {"clip": "shut_it"})
	auras.remove(BEHIND_WATER)
	if is_instance_valid(_wall) and not _wall.is_dead:
		_wall.queue_free()
	Fx.ring(get_parent(), global_position + Vector3(0, 0.5, 0), SEA, 16.0, 0.8)
	call_out("The sea throws him back!", SEA)
	for m in party():
		_hit(m, "shut_damage", &"water", "Shut It")


func incoming_damage_multiplier(hit: HitInfo) -> float:
	var m := super.incoming_damage_multiplier(hit)
	if auras.has(BEHIND_WATER):
		m *= f("wall_damage_taken")
	if auras.has(OPEN):
		m *= f("open_damage_taken")
	return m


# ---------------------------------------------------------------- roofs, waves and ropes run even while the only player is down

func _process(delta: float) -> void:
	super._process(delta)
	if is_dead or not is_engaged:
		return
	for i in sinks_in.size():
		if not is_inf(sinks_in[i]):
			sinks_in[i] = maxf(sinks_in[i] - delta, 0.0)
	if swell_left > 0.0:
		swell_left = maxf(swell_left - delta, 0.0)
		if swell_left == 0.0 and not is_puppet():
			_swell_lands()
	if is_puppet():
		return
	for m in Party.members(get_tree()):
		if not m.is_dead and room.to_local(m.global_position).y < room.SEA * 0.6:
			_anyone_wet = true
	_tick_ropes(delta)


func _tick_ropes(delta: float) -> void:
	for m in Party.members(get_tree()):
		if not m.is_dead or not m.auras.has(Party.ROPE_COMING):
			_pulling.erase(m)
			continue
		if not _pulling.has(m):
			if ropes <= 0:
				# Two fell at once and there was only one left.
				m.auras.remove(Party.ROPE_COMING)
				continue
			ropes -= 1
			_pulling[m] = f("rope_seconds")
			room.throw_rope(m.global_position)
			call_out("The Raftman throws a rope!" if ropes > 0 else "The Raftman: \"I am all out of rope!\"", Color(1.0, 0.85, 0.5))
		var was := _pulling[m]
		_pulling[m] = was - delta
		# Once: a friend's machine needs a moment to answer.
		if was > 0.0 and _pulling[m] <= 0.0:
			m.revive(f("rope_health"))


# ---------------------------------------------------------------- the end

func _cleanup() -> void:
	super._cleanup()
	swell_left = 0.0
	chopping = Vector2i(-1, -1)
	_leap_time = -1.0
	_pulling.clear()


func _die() -> void:
	if not _anyone_wet:
		event.emit(&"dry_socks", {})
		call_out("Dry Socks! Nobody touched the water.", Color(1.0, 0.85, 0.3))
	super._die()


func _on_reset() -> void:
	deck = 0
	sinks_in = [INF, INF, INF, INF]
	cut_planks.clear()
	swell_way = Vector3.ZERO
	ropes = 0
	_cut_done = false
	_anyone_wet = false
