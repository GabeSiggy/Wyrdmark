class_name Senan
extends BossBase
## Senan the Drainwarden (specs/salt-court/new-bosses.md NB10 to NB19). You decide where the water is.
## His hall has two halves. One is flooded: it Soaks and slows. The other is dry: foul air gathers.
## Turning a wheel swaps them, but only while somebody holds its plate down. His own weight will do.

const DWELLER := "res://data/enemies/kelp_strangler.tres"

var halves: Array[SluiceHalf] = []
var grate: StandardMaterial3D
var both_gates: bool = false
var stunned_left: float = 0.0
## How often he was dragged by his own plug (the feat Own Medicine).
var own_medicine: int = 0
var _start_wet: int = 0
var _plug_from: Array[bool] = [false, false]
var _refill_in: float = -1.0
var _swap_back_in: float = -1.0
var _held: Array[float] = [0.0, 0.0]
var _air_tick: float = 0.0


func _make_model() -> CharacterModel:
	var art := ArtSlot.model("senan", body_color)
	return art if art != null else SenanModel.new().build(body_color)


func _start_timers() -> void:
	timers[&"key"] = roll("first_key")
	timers[&"plug"] = roll("first_plug")


func phase_name() -> String:
	if stunned_left > 0.0:
		return "Caught in his own drain!"
	return "Both gates are open" if both_gates else ""


func net_info() -> Dictionary:
	var info := super.net_info()
	info["halves"] = halves.map(func(h: SluiceHalf) -> Array: return h.state())
	info["glow"] = cast_name == "Pull the Plug"
	return info


func apply_net_info(info: Dictionary) -> void:
	super.apply_net_info(info)
	for i in halves.size():
		halves[i].copy(info["halves"][i])
	_glow_grate(info["glow"])


## Which half this place is in, or null on the grate.
func half_at(place: Vector3) -> SluiceHalf:
	for h in halves:
		if h.holds(place):
			return h
	return null


## The hall as it is before a fight: one half full, the other dry.
func fill_hall() -> void:
	both_gates = false
	for i in 2:
		_set_wet(i, i == _start_wet, 0.1)
		halves[i].air = 0.0
		halves[i].air_safe = f("air_safe_seconds")
		halves[i].turned = 0.0
		halves[i].locked = 0.0
		halves[i].plate_down = 0.0
		_held[i] = 0.0


func _set_wet(i: int, wet: bool, seconds: float) -> void:
	halves[i].is_wet = wet
	halves[i].water.set_level(f("high_water") if wet else -0.6, seconds)
	if wet:
		halves[i].air = 0.0


func incoming_damage_multiplier(hit: HitInfo) -> float:
	return super.incoming_damage_multiplier(hit) * (1.0 + f("stunned_damage_bonus") if stunned_left > 0.0 else 1.0)


func _wants_to_move() -> bool:
	return stunned_left <= 0.0


func desired_velocity() -> Vector3:
	var h := half_at(global_position)
	return super.desired_velocity() * (1.0 - f("water_slow") if h != null and h.is_wet else 1.0)


func _boss_tick(delta: float, p: Player) -> void:
	_tick_plates(delta)
	_tick_wheels(delta)
	_tick_air(delta)
	_tick_water(delta)
	if stunned_left > 0.0:
		stunned_left -= delta
		return
	if not both_gates and health / max_health <= f("both_gates_at"):
		_open_both_gates()
	melee(delta, p, f("melee_damage"), f("melee_interval"))
	if is_casting():
		return
	if every(&"plug", roll("plug_every")):
		_pull_the_plug()
	elif every(&"key", roll("key_every")):
		_sluice_key(p)


# ---------------------------------------------------------------- what he does

## NB15: no red shape. He turns his whole body away from you first.
func _sluice_key(p: Player) -> void:
	var cast := f("key_cast")
	face_toward(aim_target(p).global_position)
	track(Telegraph.cone(get_parent(), global_position, forward(), f("key_range"), f("key_angle"), cast, _key_hit, data.shows_warning(&"key")))
	start_cast("Sluice Key", cast, false, Callable())
	pose_tell(&"windup_key", {"seconds": cast})


func _key_hit(t: Telegraph) -> void:
	if is_dead or stunned_left > 0.0:
		return
	pose_tell(&"sweep_key")
	ArtSlot.effect(get_parent(), "key_sweep", global_position, global_rotation.y)
	for m in hit_all_in(t, dmg(f("key_damage")), &"physical", "Sluice Key"):
		m.knockback(global_position, 7.0)


## NB16: the flooded half drains at once and takes everyone in it to the grate.
func _pull_the_plug() -> void:
	call_out("Senan pulls the plug! Get out of the water!", Color(0.45, 0.85, 1.0))
	for i in 2:
		_plug_from[i] = halves[i].is_wet
	start_cast("Pull the Plug", f("plug_cast"), false, _drain)
	pose_tell(&"plug", {"seconds": f("plug_cast")})
	_glow_grate(true)


func _drain() -> void:
	_glow_grate(false)
	if model != null:
		pose_tell(&"cancel")
	var caught: Array[Player] = []
	for m in party():
		var h := half_at(m.global_position)
		if h != null and h.is_wet:
			caught.append(m)
			m.drift_toward(_grate_near(m.global_position), f("plug_pull_speed"), 0.6, f("plug_pull_seconds"))
	for i in 2:
		if halves[i].is_wet:
			halves[i].water.set_level(-0.6, 0.8)
			# Its +X side always points at the grate, whichever half it is and wherever he looks.
			var turn := halves[i].global_rotation.y + (PI if halves[i].side > 0.0 else 0.0)
			ArtSlot.effect(get_parent(), "plug_pull", halves[i].global_position, turn)
	_refill_in = f("refill_seconds")
	get_tree().create_timer(f("plug_pull_seconds")).timeout.connect(_grate_hit.bind(caught))
	for i in int(f("dwellers")):
		spawn_add(load(DWELLER) as EnemyData, arena_center + to_room(Vector3(0, 0.3, -6.0 + i * 4.0)))


func _grate_hit(caught: Array[Player]) -> void:
	if is_dead or not is_engaged:
		return
	# Whoever was dragged there, and whoever stood on the grate already.
	for m in Party.members(get_tree()):
		if not m.is_dead and (m in caught or half_at(m.global_position) == null):
			Fx.spray(get_parent(), m.global_position + Vector3(0, 0.5, 0), Fx.WATER_COLOR, 30, 9.0)
			m.take_damage(dmg(f("plug_damage")), &"water", "Pull the Plug")


func to_room(v: Vector3) -> Vector3:
	return (get_parent() as Node3D).global_basis * v


## The nearest place on the grate.
func _grate_near(place: Vector3) -> Vector3:
	var room := get_parent() as Node3D
	var at := room.to_local(place)
	return room.to_global(Vector3(0, at.y, clampf(at.z, -15.0, 15.0)))


func _glow_grate(on: bool) -> void:
	if grate != null:
		grate.emission_energy_multiplier = 4.0 if on else 0.0


## NB17: at 35% health the gates give way.
func _open_both_gates() -> void:
	both_gates = true
	call_out("Both gates are open! The wheels only hold the water back for a while.", Color(0.45, 0.85, 1.0))
	if int(f("both_gates_sides")) >= 2:
		for i in 2:
			_set_wet(i, true, f("both_gates_rise"))


# ---------------------------------------------------------------- the wheels (NB12, NB13)

func _tick_plates(delta: float) -> void:
	for h in halves:
		h.plate_down = maxf(h.plate_down - delta, 0.0)
		var at := h.plate_place()
		if not Party.within(get_tree(), at, f("plate_radius")).is_empty() or _flat(global_position, at) < body_radius + f("plate_radius") * 0.5:
			h.plate_down = f("plate_stays_down")


func _tick_wheels(delta: float) -> void:
	for i in 2:
		var h := halves[i]
		h.locked = maxf(h.locked - delta, 0.0)
		var hands := not Party.within(get_tree(), h.wheel_place(), 2.4).is_empty()
		if h.locked > 0.0:
			h.turned = maxf(h.turned - delta * 0.5, 0.0)
		elif hands and h.plate_down > 0.0:
			h.turned += delta / f("wheel_seconds")
			if h.turned >= 1.0:
				_wheel_turned(i)
		else:
			h.turned = maxf(h.turned - delta, 0.0)
			if hands:
				h.slip()


func _wheel_turned(i: int) -> void:
	for h in halves:
		h.locked = f("wheel_lockout")
	event.emit(&"wheel_turned", {})
	var here := half_at(global_position)
	var was_wet := here != null and here.is_wet
	if both_gates and int(f("both_gates_sides")) >= 2:
		# Each wheel empties its own half for a while.
		halves[i].locked = f("both_gates_hold")
		halves[1 - i].locked = 0.0
		_held[i] = f("both_gates_hold")
		_set_wet(i, false, 2.5)
	else:
		_swap()
		_swap_back_in = f("both_gates_hold") if both_gates else -1.0
	call_out("The wheel turns. The water moves!", Color(0.6, 0.9, 1.0))
	if cast_name == "Pull the Plug" and was_wet and not here.is_wet:
		_caught_himself()


func _swap() -> void:
	for i in 2:
		_set_wet(i, not halves[i].is_wet, f("water_swap_seconds"))
	_refill_in = -1.0


## NB18: the water he pulled at is the water he stands in.
func _caught_himself() -> void:
	cancel_cast()
	_glow_grate(false)
	own_medicine += 1
	stunned_left = f("plug_stun")
	timers[&"key"] = maxf(timers[&"key"], stunned_left + 1.5)
	pull_toward(_grate_near(global_position), 1.2)
	pose_tell(&"dragged", {"seconds": stunned_left})
	call_out("His own drain takes him! Hit him now!", Color(0.6, 1.0, 0.6))
	event.emit(&"own_medicine", {"times": own_medicine})


func _tick_water(delta: float) -> void:
	for m in party():
		var h := half_at(m.global_position)
		if h != null and h.water.contains(m.global_position):
			m.auras.apply(&"wading", 0.4, f("water_slow"))
	if _refill_in > 0.0:
		_refill_in -= delta
		if _refill_in <= 0.0:
			for i in 2:
				if halves[i].is_wet:
					_set_wet(i, true, f("refill_seconds"))
	if _swap_back_in > 0.0:
		_swap_back_in -= delta
		if _swap_back_in <= 0.0:
			_swap()
	for i in 2:
		if _held[i] > 0.0:
			_held[i] -= delta
			if _held[i] <= 0.0 and both_gates:
				_set_wet(i, true, f("both_gates_rise"))


# ---------------------------------------------------------------- foul air (NB11)

func _tick_air(delta: float) -> void:
	_air_tick += delta
	var bite := _air_tick >= 1.0
	if bite:
		_air_tick -= 1.0
	for h in halves:
		if h.is_wet:
			continue
		h.air += delta
		var over := h.air - f("air_safe_seconds")
		if not bite or over <= 0.0:
			continue
		for m in party():
			# It creeps over the grate too, so the middle is no safe place.
			if half_at(m.global_position) in [h, null]:
				m.take_damage(dmg(f("air_damage") + f("air_growth") * over), &"nature", "Foul Air")


func _on_damaged(hit: HitInfo) -> void:
	super._on_damaged(hit)
	if hit.school == &"lightning" and not is_puppet():
		_ignite(half_at(global_position))


## Lightning in thick air: one hit for everyone in that half, him too, and the air is clean.
func _ignite(h: SluiceHalf) -> void:
	if h == null or h.is_wet or h.air < f("air_safe_seconds"):
		return
	h.air = 0.0
	if not ArtSlot.effect(get_parent(), "air_burns", h.global_position):
		Fx.disc(get_parent(), h.global_position + Vector3(0, 0.3, 0), 12.0, Color(0.7, 1.0, 0.3), 0.7)
		Fx.burst(get_parent(), h.global_position + Vector3(0, 2, 0), Color(0.8, 1.0, 0.35), 9.0, 0.6)
	call_out("The foul air catches fire!", Color(0.8, 1.0, 0.4))
	for m in party():
		if half_at(m.global_position) == h:
			m.take_damage(dmg(f("air_ignite_damage")), &"fire", "Burning air")
	health = maxf(health - dmg(f("air_ignite_damage")), 1.0)


# ---------------------------------------------------------------- the end of a try

func _let_go() -> void:
	_glow_grate(false)
	stunned_left = 0.0
	_refill_in = -1.0
	_swap_back_in = -1.0
	for m in Party.members(get_tree()):
		m.stop_drift()
		m.auras.remove(&"wading")


func _on_reset() -> void:
	_let_go()
	own_medicine = 0
	_start_wet = randi() % 2
	fill_hall()


func _die() -> void:
	if not is_puppet():
		_let_go()
		for i in 2:
			_set_wet(i, false, 6.0)
			halves[i].air = -INF
	super._die()
