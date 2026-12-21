class_name ZoneEventLogic
extends RefCounted
## One running dynamic event (zone spec Z9 to Z17). Pure data and rules: the EventSite node feeds
## it what happens in the world and asks it what to do next. A co-op host can own this object
## and send its state to the other players.

enum State { RUNNING, SUCCEEDED, FAILED }

var data: ZoneEventData
var state: State = State.RUNNING
var elapsed: float = 0.0
var time_left: float = 0.0
## Defend: the structure's health.
var structure_health: float = 0.0
## Capture: progress of each ring, 0 to 1.
var carve: Array[float] = []
var waves_spawned: int = 0
var _wave_timer: float = 0.0
## Event enemies still alive (the site keeps this up to date).
var alive_enemies: int = 0
var champion_dead: bool = false
## Player peer id (int, 1 offline) -> contribution score (Z16). Anyone with an entry took part.
var scores: Dictionary = {}


func _init(p_data: ZoneEventData) -> void:
	data = p_data
	time_left = data.time_limit
	structure_health = data.structure_health
	carve.resize(data.rings)
	carve.fill(0.0)


func is_running() -> bool:
	return state == State.RUNNING


func succeeded() -> bool:
	return state == State.SUCCEEDED


## True when the site should spawn the next wave now.
func wants_wave() -> bool:
	if not is_running() or waves_spawned >= data.waves:
		return false
	if waves_spawned == 0:
		return true
	return alive_enemies <= 0 or _wave_timer <= 0.0


func on_wave_spawned(count: int) -> void:
	waves_spawned += 1
	alive_enemies += count
	_wave_timer = data.wave_interval


func on_enemy_died() -> void:
	alive_enemies = maxi(alive_enemies - 1, 0)


func damage_structure(amount: float) -> void:
	structure_health = maxf(structure_health - amount, 0.0)


func add_score(player_id: int, amount: float) -> void:
	scores[player_id] = float(scores.get(player_id, 0.0)) + amount


## Marks a player as taking part even before they score (Z9).
func join(player_id: int) -> void:
	if not scores.has(player_id):
		scores[player_id] = 0.0


## Z12: carve one ring for `delta` seconds with this many players and enemies inside.
func carve_ring(index: int, players: int, enemies: int, delta: float) -> void:
	if index < 0 or index >= carve.size():
		return
	carve[index] = minf(carve[index] + ZoneRules.carve_rate(players, enemies, data.carve_seconds, data.carve_bonus_per_player) * delta, 1.0)


func rings_done() -> int:
	var n := 0
	for c in carve:
		if c >= 1.0:
			n += 1
	return n


## Progress shown on the banner, 0 to 1.
func progress() -> float:
	match data.kind:
		&"defend":
			return float(waves_spawned - (1 if alive_enemies > 0 else 0)) / maxf(data.waves, 1.0)
		&"capture":
			var total := 0.0
			for c in carve:
				total += c
			return total / maxf(carve.size(), 1.0)
	return 0.0


## Advances timers and decides success or failure (Z11 to Z14). A player dying never matters (Z17).
func tick(delta: float) -> void:
	if not is_running():
		return
	elapsed += delta
	_wave_timer -= delta
	if data.time_limit > 0.0:
		time_left = maxf(time_left - delta, 0.0)
	match data.kind:
		&"defend":
			if structure_health <= 0.0:
				state = State.FAILED
			elif waves_spawned >= data.waves and alive_enemies <= 0:
				state = State.SUCCEEDED
		&"capture":
			if carve.size() > 0 and rings_done() == carve.size():
				state = State.SUCCEEDED
		&"champion":
			if champion_dead:
				state = State.SUCCEEDED
		_:
			if waves_spawned >= data.waves and alive_enemies <= 0:
				state = State.SUCCEEDED
	if is_running() and data.time_limit > 0.0 and time_left <= 0.0:
		state = State.FAILED


## The follow-up event to start now, or &"" (Z10).
func next_event() -> StringName:
	match state:
		State.SUCCEEDED:
			return data.success_next
		State.FAILED:
			return data.fail_next
	return &""


func top_score() -> float:
	var top := 0.0
	for k in scores:
		top = maxf(top, float(scores[k]))
	return top


## Z16: tier for one player when the event has ended.
func tier_of(player_id: int, gold_fraction: float, silver_fraction: float) -> int:
	if not scores.has(player_id):
		return ZoneRules.TIER_NONE
	return ZoneRules.tier_for(float(scores[player_id]), maxf(top_score(), data.full_score), gold_fraction, silver_fraction, succeeded())


## For co-op: the host sends this to clients, which show it on their banners.
func to_dict() -> Dictionary:
	return {"id": data.id, "state": state, "time_left": time_left, "structure_health": structure_health,
		"carve": carve.duplicate(), "waves_spawned": waves_spawned, "alive_enemies": alive_enemies,
		"champion_dead": champion_dead, "scores": scores.duplicate()}


func from_dict(d: Dictionary) -> void:
	state = d.get("state", state) as State
	time_left = d.get("time_left", time_left)
	structure_health = d.get("structure_health", structure_health)
	var c: Array = d.get("carve", [])
	for i in mini(c.size(), carve.size()):
		carve[i] = float(c[i])
	waves_spawned = d.get("waves_spawned", waves_spawned)
	alive_enemies = d.get("alive_enemies", alive_enemies)
	champion_dead = d.get("champion_dead", champion_dead)
	scores = (d.get("scores", scores) as Dictionary).duplicate()
