class_name Ambusher
extends Enemy
## Something that waits under the water (specs/wispmire-hollow/layout.md, AM1 to AM6). Until it jumps
## nobody can see, target or hit it. All you get is bubbles, a moment before. Then it fights like any
## other enemy, and some go under and come again.

enum Way { HIDDEN, TELL, JUMP, OPEN, DIVE }
## It jumps when you are this near, or sooner when you are about to walk past it.
const TOO_NEAR := 3.4
## A jump that meets nobody ends after this many seconds.
const LONGEST_JUMP := 0.8
const WATER := Color(0.5, 0.58, 0.5)

var way := Way.HIDDEN
var _left: float = 0.0
var _aim := Vector3.ZERO
var _was_far: float = INF
var _bit: bool = false


func _ready() -> void:
	super._ready()
	_hide()


func _make_model() -> CharacterModel:
	return super._make_model() if data.rigged_model != null else SwampBeastModel.new().build(data.id)


func is_under() -> bool:
	return way in [Way.HIDDEN, Way.TELL, Way.DIVE]


func shows_health() -> bool:
	return not is_under() and super.shows_health()


func can_tab_to() -> bool:
	return not is_under() and super.can_tab_to()


func can_take_arcs() -> bool:
	return not is_under() and super.can_take_arcs()


## Nothing reaches it down there.
func incoming_damage_multiplier(hit: HitInfo) -> float:
	return 0.0 if is_under() else super.incoming_damage_multiplier(hit)


func _hide() -> void:
	way = Way.HIDDEN
	_was_far = INF
	_show(false)


func _show(on: bool) -> void:
	visible = on
	collision_layer = LAYER_ENEMY if on else 0
	if on:
		return
	for m in party_members():
		if m is Player and (m as Player).targeting.current_target == self:
			(m as Player).targeting.clear_target()


## AM1: it lets you come as near as you are going to, so it often comes from beside or behind you.
func notices(who: Node3D) -> bool:
	var far := Vector2(who.global_position.x - global_position.x, who.global_position.z - global_position.z).length()
	var leaving := far > _was_far + 0.02
	_was_far = far if far < data.ambush_reach else INF
	return far < data.ambush_reach and (far < TOO_NEAR or leaving) and absf(who.global_position.y - global_position.y) < 2.5 and sees(who)


func engage() -> void:
	var was := in_combat
	super.engage()
	if in_combat and not was and way == Way.HIDDEN:
		_warn()


## AM2: bubbles, and then it is too late.
func _warn() -> void:
	way = Way.TELL
	_left = data.ambush_tell
	Fx.spray(get_parent(), global_position + Vector3(0, 0.5, 0), WATER, 10, 2.0, false, data.ambush_tell)
	Fx.ring(get_parent(), global_position + Vector3(0, 0.5, 0), WATER, 1.3, data.ambush_tell)
	Fx.sound(get_parent(), "ambush_bubbles", global_position, 0.0)


func _process(delta: float) -> void:
	if way != Way.OPEN:
		# It can't do anything else yet.
		_attack_timer = maxf(_attack_timer, 0.6)
		_special_timer = maxf(_special_timer, 1.0)
	super._process(delta)
	if is_dead or not in_combat or is_puppet():
		return
	var p := attack_target()
	if p == null:
		return
	_left -= delta
	match way:
		Way.TELL:
			if _left <= 0.0:
				_jump(p)
		Way.JUMP:
			_fly(p)
		Way.OPEN:
			if data.ambush_dive_after > 0.0 and _left <= 0.0:
				_dive(p)
		Way.DIVE:
			if _left <= 0.0:
				_warn()


## AM3: out of the water with a wall of spray, a scream and its mouth open.
func _jump(p: Node3D) -> void:
	way = Way.JUMP
	_bit = false
	_left = LONGEST_JUMP
	_aim = p.global_position
	if data.ambush_way == &"rise":
		# It stands up right behind you.
		var back := Vector3(0, 0, 1.7).rotated(Vector3.UP, p.rotation.y)
		if not test_move(Transform3D(Basis.IDENTITY, global_position), p.global_position + back - global_position):
			global_position = Vector3(p.global_position.x + back.x, global_position.y, p.global_position.z + back.z)
		_left = 0.5
	_show(true)
	face_toward(_aim)
	if data.ambush_way == &"leap":
		external_velocity.y = 6.0
	var from := global_position + Vector3(0, 0.4, 0)
	Fx.spray(get_parent(), from, WATER, 46, 9.0, false, 0.9)
	Fx.ring(get_parent(), from, WATER, 2.6)
	Fx.sound(get_parent(), "ambush_splash", from, 4.0)
	Fx.sound(get_parent(), data.ambush_sound, from, 5.0)
	if model is SwampBeastModel:
		(model as SwampBeastModel).gape(0.5)
	elif model != null:
		model.position.y = -body_height
		var up := create_tween()
		up.tween_property(model, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## AM4: it bites once. Whoever stepped aside in time is missed.
func _fly(p: Node3D) -> void:
	if not _bit and _gap_to(p.global_position) < data.attack_range - 0.6 and absf(p.global_position.y - global_position.y) < 2.2:
		_bit = true
		_left = minf(_left, 0.15)
		p.call(&"take_damage", dmg(data.ambush_damage), &"physical", "%s's ambush" % display_name)
		Fx.sound(get_parent(), "ambush_bite", p.global_position, 2.0)
		if data.ambush_hold > 0.0:
			_cc(p, &"root", data.ambush_hold, "Caught!")
		pose_tell(&"melee_swing")
	if _left <= 0.0:
		way = Way.OPEN
		_left = data.ambush_dive_after
		_attack_timer = data.attack_interval * 0.5


## AM5: under again, and round to another side of you.
func _dive(p: Node3D) -> void:
	Fx.spray(get_parent(), global_position + Vector3(0, 0.4, 0), WATER, 22, 5.0, false, 0.7)
	Fx.sound(get_parent(), "ambush_splash", global_position, -2.0)
	_show(false)
	way = Way.DIVE
	_left = randf_range(1.3, 2.6)
	_aim = p.global_position + Vector3(0, 0, data.ambush_reach * 0.8).rotated(Vector3.UP, randf() * TAU)


func desired_velocity() -> Vector3:
	match way:
		Way.HIDDEN, Way.TELL:
			return Vector3.ZERO
		Way.JUMP:
			return Vector3.ZERO if _bit or data.ambush_way == &"rise" else _straight_to(_aim) * data.ambush_speed
		Way.DIVE:
			return _straight_to(_aim) * data.move_speed * 1.4 if _gap_to(_aim) > 0.8 else Vector3.ZERO
	return super.desired_velocity()


## AM6: when it loses you it goes under, and waits where it waited before.
func go_home() -> void:
	reset_enemy()


func reset_enemy() -> void:
	super.reset_enemy()
	if not is_dead:
		_hide()


func _die() -> void:
	_show(true)
	super._die()
