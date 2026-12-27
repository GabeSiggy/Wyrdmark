class_name LostWake
extends Interactable
## The Lost Wake, the optional event in the Fairy Ring (Wispmire spec W16). Follow the true wisp(s) for
## a while as bog dead climb out. Touching a false wisp calls another Peat Thrall; the second mistake
## ends it. Success gives everyone Lanternlight for the last boss. The host runs it; friends see the
## wisps move through the status it sends (online co-op spec N27).

signal finished(won: bool, perfect: bool)

enum State { WAITING, RUNNING, WON, LOST }

const THRALL := "res://data/enemies/peat_thrall.tres"
## The wisps' path: a circle round the hawthorn that breathes in and out.
const MIDDLE := 9.5
const BREATH := 3.5

var state: State = State.WAITING
var followed: float = 0.0
var mistakes: int = 0
var bearer: LanternBearer = null
var _tuning: BogTuning
var _age: float = 0.0
var _true: Array[WispLight] = []
var _false: Array[WispLight] = []
## Seconds each false wisp stays dark after a touch.
var _dark: Array[float] = []
var _wave_timer: float = 0.0
var _enemies: Array[Enemy] = []


func _ready() -> void:
	super._ready()
	host_only = true
	touch_radius = 0.0
	use_radius = 5.0
	prompt = "Join the Lost Wake"
	_tuning = load("res://data/dungeons/wispmire/bog.tres")
	Net.things.register(self, &"lost_wake")
	for i in _size(_tuning.wake_true_wisps):
		_true.append(WispLight.make(self, true_at(i), WispmireScenery.TRUE_WISP, 1.2))
	for i in _size(_tuning.wake_false_wisps):
		_false.append(WispLight.make(self, false_at(i), WispmireScenery.WISP, 0.0, false))
		_dark.append(0.0)
	_show_wisps()


func _size(list: Array[int]) -> int:
	return Party.by_size(list, Game.party_size)


## Where a true wisp is now, round the event's centre.
func true_at(i: int) -> Vector3:
	return _on_path(TAU * i / maxf(_true.size(), 1.0) + _turned(), _age * 0.7 + i)


## False wisps go round the other way, so they cross the true one's path.
func false_at(i: int) -> Vector3:
	return _on_path(TAU * (i + 0.5) / _size(_tuning.wake_false_wisps) - _turned() * 0.8, _age * 0.9 + i * 2.1)


func _turned() -> float:
	return _age * _tuning.wake_wisp_speed / MIDDLE


func _on_path(angle: float, breath: float) -> Vector3:
	var r := MIDDLE + sin(breath) * BREATH
	return Vector3(cos(angle) * r, 1.2, sin(angle) * r)


func current_prompt(_p: Player) -> String:
	return prompt if state == State.WAITING else ""


func interact(_p: Player) -> void:
	if state != State.WAITING:
		return
	state = State.RUNNING
	_age = 0.0
	followed = 0.0
	mistakes = 0
	_wave_timer = 2.0
	if _size(_tuning.wake_bearers) > 0:
		bearer = LanternBearer.new()
		bearer.hits_left = _tuning.wake_bearer_hits
		bearer.position = global_position + Vector3(0, 0, 4)
		get_parent().add_child(bearer)
	Net.announce_all("The Lost Wake begins. Follow the warm light, touch no pale one.%s" % (" Guard the lantern-bearer!" if bearer != null else ""), WispmireScenery.TRUE_WISP)


func _show_wisps() -> void:
	for i in _true.size():
		_true[i].visible = state == State.RUNNING
		_true[i].position = true_at(i)
	for i in _false.size():
		_false[i].visible = state == State.RUNNING and _dark[i] <= 0.0
		_false[i].position = false_at(i)


func _process(delta: float) -> void:
	super._process(delta)
	if state == State.RUNNING:
		_age += delta
		if Net.is_authority():
			_run(delta)
	_show_wisps()


func _run(delta: float) -> void:
	var alive := Party.alive(get_tree())
	if alive.is_empty():
		_reset()
		return
	if _all_followed():
		followed += delta
	for i in _false.size():
		_dark[i] = maxf(_dark[i] - delta, 0.0)
		if _dark[i] <= 0.0 and not Party.within(get_tree(), global_position + false_at(i), _tuning.wisp_touch_radius).is_empty():
			_dark[i] = _tuning.wisp_dark_seconds
			_mistake(global_position + false_at(i))
			if state != State.RUNNING:
				return
	_wave_timer -= delta
	if _wave_timer <= 0.0:
		_wave_timer = _tuning.wake_wave_interval
		for i in _size(_tuning.wake_bog_dead):
			_climb_out()
	if bearer != null:
		_walk_bearer(delta)
		if not bearer.standing():
			_end(false, "The lantern-bearer falls. The wake is over.")
			return
	if followed >= _tuning.wake_seconds:
		_end(true, "The lost are found! Lanternlight: you see farther, and Síofra's copies can't fool you.")


## Every true wisp needs someone near it. A party that lost members only has to follow as many as are left.
func _all_followed() -> bool:
	var needed := mini(_true.size(), Party.alive(get_tree()).size())
	var n := 0
	for i in _true.size():
		if not Party.within(get_tree(), global_position + true_at(i), _tuning.wake_follow_radius).is_empty():
			n += 1
	return n >= needed


func _mistake(at: Vector3) -> void:
	mistakes += 1
	Fx.burst(get_parent(), at, WispmireScenery.WISP, 2.0)
	if mistakes >= _tuning.wake_max_mistakes:
		_end(false, "Another false light! The wake is over.")
		return
	Net.announce_all("A false light! The bog sends another of its dead. One more mistake ends the wake.", Color(1.0, 0.6, 0.4))
	_climb_out()


func _climb_out() -> void:
	var a := randf() * TAU
	var at := global_position + Vector3(cos(a) * 14.0, 0.2, sin(a) * 14.0)
	Fx.spray(get_parent(), at, WispmireScenery.PEAT, 24, 6.0, true)
	var e := Enemy.from_data(load(THRALL)) as BogEnemy
	e.position = at
	e.objective = bearer
	get_parent().add_child(e)
	e.global_position = at
	e.spawn_position = at
	if bearer == null:
		e.engage()
	_enemies.append(e)


## The bearer walks a slow round inside the wisps' circle.
func _walk_bearer(_delta: float) -> void:
	var a := _age * 0.18 + PI * 0.5
	bearer.global_position = global_position + Vector3(cos(a), 0, sin(a)) * 4.5


func _end(won: bool, text: String) -> void:
	state = State.WON if won else State.LOST
	Net.announce_all(text, WispmireScenery.TRUE_WISP if won else Color(1.0, 0.5, 0.4))
	_clean_up()
	finished.emit(won, won and mistakes == 0)


func _reset() -> void:
	state = State.WAITING
	_clean_up()


func _clean_up() -> void:
	for e in _enemies:
		if is_instance_valid(e) and not e.is_dead:
			e._fade()
	_enemies.clear()
	if bearer != null and is_instance_valid(bearer):
		bearer.queue_free()
	bearer = null


func net_info() -> Dictionary:
	var dark: Array[bool] = []
	for d in _dark:
		dark.append(d > 0.0)
	# Whole seconds only, so this isn't sent ten times a second.
	return {"state": state, "age": snappedf(_age, 1.0), "followed": floorf(followed), "dark": dark}


func apply_net_info(info: Dictionary) -> void:
	state = info["state"]
	followed = info["followed"]
	if absf(_age - float(info["age"])) > 0.8:
		_age = info["age"]
	for i in mini(_dark.size(), (info["dark"] as Array).size()):
		_dark[i] = 1.0 if info["dark"][i] else 0.0
