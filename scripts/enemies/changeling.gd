class_name Changeling
extends BogEnemy
## A fairy that wears a player's shape and turns their abilities on them (Wispmire spec W13).
## In the Halls it copies whoever hit it last and the ability they hit it with. In Síofra's court each
## one is somebody's twin: it keeps that player's shape and works through abilities off their bar.

## What it can do now, used in turn.
var moves: Array[AbilityData] = []
## The player this is a twin of, or null for the Halls' changelings.
var twin_of: Player = null
var _next: int = 0


func become_twin_of(who: Player, bar: Array[AbilityData]) -> void:
	twin_of = who
	moves = MirrorMove.pick(bar, data.mimic_moves)
	auras.apply(Disguise.WEARING, INF, Disguise.number_of(who))


func _on_damaged(hit: HitInfo) -> void:
	super._on_damaged(hit)
	var who := hit.source as Player
	if twin_of != null or who == null or hit.amount <= 0.0 or is_dead:
		return
	var number := Disguise.number_of(who)
	if not auras.has(Disguise.WEARING) or int(auras.value(Disguise.WEARING)) != number:
		auras.apply(Disguise.WEARING, INF, number)
	var a := MirrorMove.find(who.party_class_id(), hit.ability_id)
	if a != null:
		moves = [a]


func reset_enemy() -> void:
	super.reset_enemy()
	if twin_of == null:
		moves.clear()


func _special_body(p: Node3D) -> void:
	if moves.is_empty():
		_special_timer = 1.0
		return
	var a := moves[_next % moves.size()]
	_next += 1
	_perform(a, p)


func _perform(a: AbilityData, p: Node3D) -> void:
	var cast_time := _slowed(data.special_cast_time)
	var to := p.global_position - global_position
	to.y = 0.0
	var level := get_parent()
	match MirrorMove.of(a):
		MirrorMove.Kind.BOLT:
			start_cast(a.display_name, cast_time, true, _bolt.bind(a))
		MirrorMove.Kind.HUSH:
			start_cast(a.display_name, cast_time, true, _hush.bind(a))
		MirrorMove.Kind.CONE:
			_active_telegraph = Telegraph.cone(level, global_position, to, 7.0, 90.0, cast_time, _area.bind(a), data.special_warned)
			start_cast(a.display_name, cast_time, false, Callable())
		MirrorMove.Kind.LINE:
			_active_telegraph = Telegraph.line(level, global_position, to, data.special_radius, 1.8, cast_time, _area.bind(a), Telegraph.LEGACY_KIND_COLORS[Telegraph.Kind.DANGER], data.special_warned)
			start_cast(a.display_name, cast_time, false, Callable())
		MirrorMove.Kind.BLAST:
			_active_telegraph = Telegraph.circle(level, p.global_position, clampf(a.radius, 3.0, 5.0), cast_time, _area.bind(a), Telegraph.LEGACY_KIND_COLORS[Telegraph.Kind.DANGER], data.special_warned)
			start_cast(a.display_name, cast_time, false, Callable())
		MirrorMove.Kind.WARD:
			auras.apply(&"shelled", data.special_seconds)
			Fx.ring(level, global_position + Vector3(0, 0.5, 0), a.color, 1.8)
			_show(a)
		MirrorMove.Kind.MEND:
			start_cast(a.display_name, cast_time, true, _mend.bind(a))
		MirrorMove.Kind.LEAP:
			_show(a)
			pull_toward(p.global_position - to.normalized() * 2.0, 0.6)


## Friends see the gesture too: the copy's shape plays it on their screens.
func _show(a: AbilityData) -> void:
	_release()
	_disguise.act(a)


func _bolt(a: AbilityData) -> void:
	_show(a)
	var p := _target_in_sight()
	if p != null:
		Fx.streak(get_parent(), center(), p.call(&"center"), a.color, 0.16, 0.25)
		_hurt(p, a)


func _hush(a: AbilityData) -> void:
	_show(a)
	var p := _target_in_sight()
	if p != null:
		Fx.streak(get_parent(), center(), p.call(&"center"), a.color, 0.16, 0.25)
		_cc(p, &"silence", _tuning().trash_silence_seconds, a.display_name)


func _mend(a: AbilityData) -> void:
	_show(a)
	heal(max_health * data.mend_share)


func _area(t: Telegraph, a: AbilityData) -> void:
	_show(a)
	Fx.burst(get_parent(), t.global_position + Vector3(0, 0.6, 0), a.color, 2.0)
	for m in Party.in_telegraph(get_tree(), t).filter(sees):
		_hurt(m, a)


func _hurt(p: Node3D, a: AbilityData) -> void:
	p.call(&"take_damage", dmg(data.special_damage), a.school if a.school != &"none" else &"nature", "%s's %s" % [display_name, a.display_name])
