class_name Townsfolk
extends Enemy
## Someone who still lives in the drowned city (specs/salt-court, Oran). Calm, they walk about and get in the
## way. Oran's bell makes some of them attack for a while. They never die: at no health they drop to their
## knees and are out of it for a time.

## Attacking you, while it lasts.
const TURNED := &"turned"
const DOWN := &"downed"
const STROLL := 1.5

## A hit that did damage.
signal hurt(who: Townsfolk)
signal went_down(who: Townsfolk)

## The middle of the place they walk about in, and how far they go from it.
var home: Vector3
var home_radius: float = 0.0
## Stand here instead of walking about (in front of Oran). INF = no.
var post: Vector3 = Vector3.INF
var down_seconds: float = 20.0
var look: int = 0
var _goal: Vector3
var _rest: float = 0.0


func _ready() -> void:
	super._ready()
	_goal = global_position
	_rest = randf_range(0.0, 4.0)


func _make_model() -> CharacterModel:
	return TownsfolkModel.new().build(data, look)


func is_turned() -> bool:
	return auras.has(TURNED)


func is_down() -> bool:
	return auras.has(DOWN)


func can_take_arcs() -> bool:
	return false


func can_tab_to() -> bool:
	return is_turned()


## Being hit doesn't start a fight with them: only the bell does.
func engage() -> void:
	if is_turned():
		super.engage()


func turn(seconds: float) -> void:
	post = Vector3.INF
	auras.apply(TURNED, seconds)
	engage()


func calm() -> void:
	auras.remove(TURNED)
	in_combat = false
	threat.clear()
	cancel_cast()
	_goal = global_position


func incoming_damage_multiplier(hit: HitInfo) -> float:
	return 0.0 if is_down() else super.incoming_damage_multiplier(hit)


func _on_damaged(hit: HitInfo) -> void:
	super._on_damaged(hit)
	if hit.amount > 0.0:
		hurt.emit(self)


func _die() -> void:
	health = 1.0
	dots.clear()
	calm()
	auras.apply(DOWN, down_seconds)
	Fx.floating_text(get_parent(), center() + Vector3(0, 1.0, 0), "Down!", Color(1.0, 0.7, 0.4), true)
	went_down.emit(self)


func _process(delta: float) -> void:
	super._process(delta)
	(model as TownsfolkModel).show_turned(is_turned())
	(model as TownsfolkModel).show_down(is_down())
	_name_label.text = "Turned on you" if is_turned() else display_name
	_name_label.modulate = TownsfolkModel.TURNED if is_turned() else TownsfolkModel.CALM.lightened(0.5)
	if is_puppet():
		return
	if in_combat and not is_turned():
		calm()
	if is_down():
		health = maxf(1.0, max_health * (1.0 - auras.remaining(DOWN) / down_seconds))
		return
	if not in_combat:
		_rest -= delta
		var way := Vector3(velocity.x, 0, velocity.z)
		if way.length() > 0.3:
			face_toward(global_position + way)


func desired_velocity() -> Vector3:
	if is_down() or auras.has(&"stunned"):
		return Vector3.ZERO
	if is_turned():
		return super.desired_velocity()
	var at := post if post != Vector3.INF else _goal
	var to := at - global_position
	to.y = 0.0
	if to.length() > 0.5:
		return to.normalized() * (data.move_speed if post != Vector3.INF else STROLL)
	if post == Vector3.INF and _rest <= 0.0:
		_rest = randf_range(6.0, 16.0)
		var a := randf() * TAU
		_goal = home + Vector3(cos(a), 0, sin(a)) * home_radius * sqrt(randf())
	return Vector3.ZERO


func reset_enemy() -> void:
	super.reset_enemy()
	post = Vector3.INF
	_goal = spawn_position
