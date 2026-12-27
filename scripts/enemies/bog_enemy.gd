class_name BogEnemy
extends Enemy
## Wispmire Hollow's trash and the small things its bosses send out (Wispmire spec, trash table). They
## move and fight like every enemy; only their specials live here. Numbers are in data/enemies/.

## Set on wisps Old Lanthorn herds: they drift this way instead of chasing anyone.
var course: Vector3 = Vector3.ZERO
## Something to reach and hit when nobody is fighting it: the Lost Wake's lantern-bearer.
var objective: LanternBearer = null
## Who a Peat Thrall is holding under.
var _held: Player = null
var _disguise: Disguise


func _ready() -> void:
	super._ready()
	_disguise = Disguise.new(self)
	add_child(_disguise)


## False lights and Síofra's copies have no shadow of their own: that is how you tell them from the real one.
func _is_copy() -> bool:
	return data.inert and data.rigged_model != null


func _build_body() -> void:
	super._build_body()
	if _is_copy():
		for m: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A copy that gets hit flickers. With Lanternlight you see at once that it isn't her (W16).
func _show_copy() -> void:
	model.visible = not auras.has(Disguise.FLICKERING) or int(Game.time * 14.0) % 2 == 0
	var me := get_tree().get_first_node_in_group(&"player") as Player
	set_shown_name(display_name + (" (a glamour)" if me != null and me.auras.has(&"lanternlight") else ""))


func _make_model() -> CharacterModel:
	if data.rigged_model != null:
		return RealTrashModel.new().build(data)
	return super._make_model()


## A bar over a friend's face would give the glamour away (HB3).
func shows_health() -> bool:
	return super.shows_health() and (auras.has(Disguise.FLICKERING) or not (auras.has(Disguise.GLAMOURED) or auras.has(Disguise.WEARING)))


func set_shown_name(text: String) -> void:
	if _name_label.text != text:
		_name_label.text = text


func _bog() -> BogController:
	return BogController.active(get_tree())


## Any hit shows what is under a glamour for a moment, and flickers it for everyone.
func _on_damaged(hit: HitInfo) -> void:
	super._on_damaged(hit)
	if auras.has(Disguise.GLAMOURED) or auras.has(Disguise.WEARING) or _is_copy():
		auras.apply(Disguise.FLICKERING, _bog().tuning.flicker_seconds if _bog() != null else 1.0)
	if _held != null and hit.amount > 0.0 and hit.source != _held:
		_free_held()
	_throw_back(hit)


## Briar Ward: damage dealt from far away comes back at whoever dealt it.
func _throw_back(hit: HitInfo) -> void:
	var from := hit.source as Player
	if not auras.has(&"briar_ward") or from == null or hit.amount <= 0.0:
		return
	if from.global_position.distance_to(global_position) <= data.reflect_beyond:
		return
	Fx.streak(get_parent(), center(), from.center(), WispmireScenery.MOSS.lightened(0.4), 0.1, 0.3)
	from.take_damage(minf(hit.amount * data.reflect_share, dmg(data.reflect_cap)), &"nature", data.special_name)


func _process(delta: float) -> void:
	super._process(delta)
	if not is_dead and _is_copy():
		_show_copy()
	if is_dead or is_puppet():
		return
	if data.special == &"herd":
		for m in Party.within(get_tree(), global_position, _bog().tuning.wisp_touch_radius):
			_touch(m)
			health = 0.0
			_die()
			return
	if _goes_for_objective():
		face_toward(objective.global_position)
		if global_position.distance_to(objective.global_position) <= data.attack_range + 0.8:
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				_attack_timer = data.attack_interval
				pose_tell(&"melee_swing")
				objective.strike()


func _goes_for_objective() -> bool:
	return not in_combat and is_instance_valid(objective) and objective.standing()


func desired_velocity() -> Vector3:
	if is_dead:
		return Vector3.ZERO
	if course != Vector3.ZERO:
		return course * data.move_speed
	if _goes_for_objective():
		var to := objective.global_position - global_position
		to.y = 0.0
		return to.normalized() * data.move_speed if to.length() > data.attack_range else Vector3.ZERO
	# A will-o'-wisp that just touched someone drifts off before it tries again.
	if data.special == &"false_light" and in_combat and _in_sight and _attack_timer > data.attack_interval * 0.5:
		var p := attack_target()
		if p != null:
			var away := global_position - p.global_position
			away.y = 0.0
			return away.normalized() * data.move_speed * 0.6 if away.length() < 12.0 else Vector3.ZERO
	return super.desired_velocity()


func _auto_attack(p: Node3D) -> void:
	match data.special:
		&"false_light":
			pose_tell(&"melee_swing")
			if p is Player:
				_touch(p)
		&"herd":
			pass
		_:
			super._auto_attack(p)


## False Light: the touch burns a little and drags you to deep water. With none near, back the way you came.
func _touch(p: Player) -> void:
	Fx.burst(get_parent(), p.center(), WispmireScenery.WISP, 1.6)
	p.take_damage(dmg(data.special_damage), &"nature", "%s's %s" % [display_name, data.special_name])
	_bog().pull_to_pool(p, data.special_distance, p.global_position + Vector3(0, 0, data.special_distance))


# ---------------------------------------------------------------- specials

func _special_body(p: Node3D) -> void:
	var cast_time := _slowed(data.special_cast_time)
	var too_far := global_position.distance_to(p.global_position) > data.special_radius
	match data.special:
		&"drag_under":
			if too_far:
				_special_timer = 1.0
				return
			_active_telegraph = Telegraph.circle(get_parent(), p.global_position, 1.8, cast_time, _drag_done, Telegraph.LEGACY_KIND_COLORS[Telegraph.Kind.MARK], data.special_warned)
			start_cast(data.special_name, cast_time, false, Callable())
		&"wail":
			start_cast(data.special_name, cast_time, true, _wail_done)
		&"slean_swing":
			if too_far:
				_special_timer = 1.0
				return
			_active_telegraph = Telegraph.line(get_parent(), global_position, forward(), data.special_radius, 2.4, cast_time, _slean_done, Telegraph.LEGACY_KIND_COLORS[Telegraph.Kind.DANGER], data.special_warned)
			start_cast(data.special_name, cast_time, false, Callable())
		&"oar_throw":
			if too_far:
				_special_timer = 1.0
				return
			_active_telegraph = Telegraph.line(get_parent(), global_position, p.global_position - global_position, data.special_radius, 1.8, cast_time, _oar_done, Telegraph.LEGACY_KIND_COLORS[Telegraph.Kind.DANGER], data.special_warned)
			start_cast(data.special_name, cast_time, false, Callable())
		&"dazzle":
			if too_far:
				_special_timer = 1.0
				return
			_active_telegraph = Telegraph.cone(get_parent(), global_position, p.global_position - global_position, data.special_radius, data.special_angle, cast_time, _dazzle_done, data.special_warned)
			start_cast(data.special_name, cast_time, false, Callable())
		&"glamour":
			if _to_glamour() == null:
				_special_timer = 2.0
				return
			start_cast(data.special_name, cast_time, true, _glamour_done)
		&"briar_ward":
			auras.apply(&"briar_ward", data.special_seconds)
			Fx.spikes(get_parent(), global_position, WispmireScenery.MOSS.lightened(0.2), 1.6, 12, 1.4, 1.2)
			pose_tell(&"windup_special", {"seconds": 0.6})
			get_tree().create_timer(0.8).timeout.connect(_release)
		&"false_light", &"herd":
			pass
		_:
			super._special_body(p)


func _hit_members(t: Telegraph) -> Array[Player]:
	_release()
	var hit := Party.in_telegraph(get_tree(), t).filter(sees)
	for m in hit:
		m.take_damage(dmg(data.special_damage), &"physical", "%s's %s" % [display_name, data.special_name])
	return hit


## Drag Under: held in the mire until it ends or a friend hits the thrall.
func _drag_done(t: Telegraph) -> void:
	Fx.spray(get_parent(), t.global_position + Vector3(0, 0.3, 0), WispmireScenery.PEAT, 24, 5.0, true)
	for m in _hit_members(t):
		if _held == null and _cc(m, &"root", data.special_seconds, "Dragged under"):
			_held = m
			m.auras.apply(&"dragged_under", data.special_seconds)
			get_tree().create_timer(data.special_seconds).timeout.connect(func() -> void: _held = null)


func _free_held() -> void:
	if is_instance_valid(_held):
		_held.auras.remove(&"rooted")
		_held.auras.remove(&"dragged_under")
		_held.tell("A friend pulled you free!", Color(0.6, 1.0, 0.6))
	_held = null


func _wail_done() -> void:
	_release()
	Fx.ring(get_parent(), global_position + Vector3(0, 0.4, 0), Color(0.5, 0.75, 0.85), data.special_radius, 0.7)
	for m in Party.within(get_tree(), global_position, data.special_radius).filter(sees):
		m.take_damage(dmg(data.special_damage), &"shadow", "%s's %s" % [display_name, data.special_name])
		_bog().pull_to_pool(m, data.special_distance, global_position)


## Slean Swing: the cut fills with bog water.
func _slean_done(t: Telegraph) -> void:
	_hit_members(t)
	Fx.spray(get_parent(), t.global_position + forward() * data.special_radius * 0.5, WispmireScenery.PEAT, 36, 6.0, true)
	BogPatch.strip(get_parent(), t.global_position, t.global_rotation.y, BogRules.Ground.POOL, data.special_radius, 2.4, data.special_seconds)


func _oar_done(t: Telegraph) -> void:
	Fx.hurl(get_parent(), &"spear", center(), t.global_position - t.global_basis.z * data.special_radius + Vector3(0, 1, 0), Props.PALE_WOOD, 0.3, 1.4)
	for m in _hit_members(t):
		m.knockback(global_position, data.special_distance)


## Dazzle only blinds someone who looks at it.
func _dazzle_done(t: Telegraph) -> void:
	Fx.flash(get_parent(), center(), WispmireScenery.WISP, 7.0, 12.0, 0.4)
	for m in _hit_members(t):
		var to := global_position - m.global_position
		to.y = 0.0
		if m.facing().dot(to.normalized()) > 0.0:
			m.auras.apply(&"dazzled", data.special_seconds)


## The strongest ally that isn't hidden yet.
func _to_glamour() -> EnemyBase:
	var best: EnemyBase = null
	for ally in _allies():
		if ally is BogEnemy and not ally.auras.has(Disguise.GLAMOURED) and not ally.auras.has(Disguise.WEARING) and (best == null or ally.health > best.health):
			best = ally
	return best


func _glamour_done() -> void:
	_release()
	var ally := _to_glamour()
	var friends := Party.alive(get_tree())
	if ally == null or friends.is_empty():
		return
	Fx.burst(get_parent(), ally.center(), WispmireScenery.FAE, 2.0)
	ally.auras.apply(Disguise.GLAMOURED, data.special_seconds, Disguise.number_of(friends.pick_random()))
	Net.announce_all("One of them wears a friend's face. Hit it to see through the glamour!", WispmireScenery.FAE)


func _die() -> void:
	_free_held()
	auras.clear()
	super._die()


func reset_enemy() -> void:
	_free_held()
	super.reset_enemy()
