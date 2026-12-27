class_name TheNine
extends BossBase
## The Nine (specs/salt-court/new-bosses.md NB30 to NB39): three kinds of voice, and you choose which to
## silence first. This is the choir as a whole. It has no body: its health is that of its singers added
## up, it says who sings when, and it works out what the songs do to you.

const VOICES: Array[StringName] = [&"low", &"middle", &"high"]

var singers: Array[Singer] = []
## Serenades that were sung to the end (the feat Perfect Pitch).
var serenades: int = 0
## By network id: seconds stood still during a lullaby, share of a shriek heard, last place seen.
var _still: Dictionary = {}
var _heard: Dictionary = {}
var _was_at: Dictionary = {}
var _siren: Singer = null
var _siren_left: float = 0.0
var _struck: Array[Player] = []


func _ready() -> void:
	super._ready()
	# Nobody can aim at a choir, only at a singer.
	remove_from_group(&"enemies")
	collision_layer = 0
	collision_mask = 0


func _build_body() -> void:
	_build_name_label()
	_name_label.visible = false


func _build_rings() -> void:
	pass


func _physics_process(_delta: float) -> void:
	pass


## Who fights: at least two of each voice, the rest at random, the same on every friend's machine.
func pick_voices() -> Array[StringName]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([Game.level_seed, "nine"])
	var between: Array = v("singers")
	var count := rng.randi_range(int(between[0]), int(between[1]))
	var out: Array[StringName] = []
	for voice in VOICES:
		out.append_array([voice, voice])
	var spare: Array[StringName] = VOICES.duplicate()
	while out.size() < count and not spare.is_empty():
		var extra := spare[rng.randi() % spare.size()]
		spare.erase(extra)
		out.append(extra)
	return out


func add_singers(level: Node3D) -> void:
	var voices := pick_voices()
	max_health = 0.0
	for i in voices.size():
		var s := Singer.make(voices[i], self)
		var a := TAU * (i * 4 % voices.size() + 0.5) / voices.size()
		var out := {&"low": 6.0, &"middle": 11.0, &"high": 16.0}[voices[i]] as float
		s.position = Vector3(sin(a) * out, 0.1, cos(a) * out)
		level.add_child(s)
		s.spawn_position = s.global_position
		s.face_toward(arena_center)
		singers.append(s)
		max_health += s.max_health
	health = max_health


func alive(voice: StringName = &"") -> Array[Singer]:
	return singers.filter(func(s: Singer) -> bool: return not s.is_dead and (voice == &"" or s.voice == voice))


func singing(voice: StringName = &"") -> Array[Singer]:
	return alive(voice).filter(func(s: Singer) -> bool: return s.is_singing())


func phase_name() -> String:
	var names: Array[String] = []
	for voice in VOICES:
		var n := alive(voice).size()
		names.append("%s %d" % [String(voice).capitalize(), n] if n > 0 else "%s silent" % String(voice).capitalize())
	return "   ".join(names)


func _start_timers() -> void:
	for voice in VOICES:
		timers[voice] = roll("first_" + voice)
	for s in singers:
		s.in_combat = true


func _process(delta: float) -> void:
	if not is_dead and not is_puppet():
		health = 0.0
		for s in singers:
			health += maxf(s.health, 0.0)
		if is_engaged and alive().is_empty():
			_die()
			return
	super._process(delta)


func _boss_tick(delta: float, _p: Player) -> void:
	var gone := VOICES.filter(func(voice: StringName) -> bool: return alive(voice).is_empty()).size()
	for voice in VOICES:
		var able := alive(voice)
		if able.is_empty() or timers[voice] > 0.0:
			continue
		able = able.filter(func(s: Singer) -> bool: return not s.auras.has(&"locked_out") and not s.auras.has(&"stunned"))
		if able.is_empty() or not singing(voice).is_empty() or singing().size() >= int(f("songs_at_once")):
			timers[voice] = 1.5
			continue
		var gap := roll("song_every") - (f("trio_haste") if alive(voice).size() >= 3 else 0.0)
		timers[voice] = gap * (1.0 - f("silenced_voice_haste") * gone)
		_start_song(able.pick_random())
	_tick_lullaby(delta)
	_tick_shriek(delta)
	_tick_siren(delta)
	for m in party():
		_was_at[m.peer_id] = m.global_position


func _start_song(s: Singer) -> void:
	s.sing()
	match s.voice:
		&"low":
			_still.clear()
			call_out("A lullaby. Keep moving!", Color(0.45, 0.6, 1.0))
		&"middle":
			call_out("A serenade! Stop her before she finishes!", Color(1.0, 0.8, 0.4))
		&"high":
			_heard.clear()
			call_out("A shriek. Don't look at her!", Color(0.92, 0.97, 1.0))


## A song was sung to the end.
func song_done(s: Singer) -> void:
	s.pose_tell(&"hush")
	match s.voice:
		&"low":
			for m in party():
				if float(_still.get(m.peer_id, 0.0)) >= f("lullaby_still"):
					m.stun(f("lullaby_sleep"), "You fall asleep")
			_still.clear()
		&"middle":
			_answer_the_siren(s)
		&"high":
			_heard.clear()


# ---------------------------------------------------------------- the low voice (NB30)

## Standing still makes you sleepier. Being dragged by a siren counts as standing still, being
## paralysed doesn't count at all.
func _tick_lullaby(delta: float) -> void:
	if singing(&"low").is_empty():
		return
	for m in party():
		if m.auras.has(&"stunned"):
			continue
		var still: float = _still.get(m.peer_id, 0.0)
		var moved := m.global_position.distance_to(_was_at.get(m.peer_id, m.global_position)) / maxf(delta, 0.001)
		if moved < 0.8 or m.auras.has(&"charmed"):
			still += delta
			_still[m.peer_id] = still
		if still > 0.3:
			m.auras.apply(&"sleepy", 0.5, f("lullaby_slow") * clampf(still / f("lullaby_still"), 0.0, 1.0))


# ---------------------------------------------------------------- the middle voice (NB31)

func _answer_the_siren(s: Singer) -> void:
	serenades += 1
	event.emit(&"serenade_heard", {})
	_siren = s
	_siren_left = f("serenade_seconds")
	_struck.clear()
	call_out("You can't help it. You walk to her.", Color(1.0, 0.8, 0.4))
	for m in party():
		m.auras.apply(&"charmed", _siren_left)
		if not m is RemotePlayer and m.combat != null:
			m.combat.interrupt_own_cast("charmed")
		m.drift_toward(s.global_position, f("serenade_walk"), 1.2, _siren_left)


func _tick_siren(delta: float) -> void:
	if _siren == null:
		return
	_siren_left -= delta
	if _siren.is_dead or _siren_left <= 0.0:
		_free_everyone()
		return
	for m in party():
		if not m in _struck and m.auras.has(&"charmed") and _flat(m.global_position, _siren.global_position) < 2.4:
			_struck.append(m)
			m.auras.remove(&"charmed")
			m.stop_drift()
			_siren.pose_tell(&"melee_swing")
			Fx.burst(get_parent(), m.center(), SingerModel.LIGHTS[&"middle"], 2.0)
			m.take_damage(dmg(f("serenade_damage")), &"shadow", "The siren's kiss")


func _free_everyone() -> void:
	_siren = null
	for m in Party.members(get_tree()):
		if m.auras.has(&"charmed"):
			m.auras.remove(&"charmed")
			m.stop_drift()


# ---------------------------------------------------------------- the high voice (NB32)

func _tick_shriek(delta: float) -> void:
	var loud := singing(&"high")
	if loud.is_empty():
		return
	for m in party():
		var heard: float = _heard.get(m.peer_id, 0.0)
		if m.auras.has(&"stunned"):
			heard = 0.0
		elif looks_at(m, loud[0]):
			heard += delta / f("look_seconds")
		else:
			heard = maxf(heard - delta * f("look_drain") / f("look_seconds"), 0.0)
		if heard >= 1.0:
			heard = 0.0
			m.auras.remove(&"shriek")
			m.stun(f("paralysed_seconds"), "Paralysed by the sound")
		_heard[m.peer_id] = heard
		if heard > 0.02:
			m.auras.apply(&"shriek", 0.4, heard)


## She is near the middle of your screen and nothing is in the way. For a friend, the host only knows
## which way they face.
func looks_at(m: Player, s: Singer) -> bool:
	var face := s.global_position + Vector3(0, s.body_height * 0.8, 0)
	var eye := m.global_position + Vector3(0, 1.7, 0)
	var way := -m.global_basis.z
	var to := face - eye
	if m.camera != null:
		eye = m.camera.global_position
		way = -m.camera.global_basis.z
		to = face - eye
	else:
		to.y = 0.0
	if rad_to_deg(way.angle_to(to)) > f("look_degrees"):
		return false
	var ray := PhysicsRayQueryParameters3D.create(eye, face, LAYER_WORLD)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


# ---------------------------------------------------------------- the end of a try

func _let_go() -> void:
	_free_everyone()
	_still.clear()
	_heard.clear()
	for m in Party.members(get_tree()):
		m.auras.remove(&"sleepy")
		m.auras.remove(&"shriek")


func reset_boss() -> void:
	super.reset_boss()
	for s in singers:
		s.rise_again()


func _on_reset() -> void:
	_let_go()
	serenades = 0


func skip_boss() -> void:
	super.skip_boss()
	_let_go()
	for s in singers:
		s.is_dead = true
		s.visible = false
		s.collision_layer = 0
		s.process_mode = Node.PROCESS_MODE_DISABLED


func _die() -> void:
	if not is_puppet():
		_let_go()
	super._die()
