class_name SaplingsSeerCombat
extends OghamSeerCombat
## TRIAL: the Seer as a summoner who builds and breaks (specs/four-spells FS14 to FS20, the owner's
## ideas in specs/class-mechanics). Spells grow saplings that walk with her or sit on someone, and raise
## things in the world. Breaking a raised thing, a stomp or a thrown stone sets the saplings off.
## Only the four-spell trial makes this one; what isn't named here is the normal Seer.
## Rules: Saplings. Numbers: data/tuning/saplings.tres.

const PILLAR := &"pillar"
const CIRCLE := &"circle"
const RING := &"ring"
const WALL := &"wall"
const KIND_COLORS: Dictionary[StringName, Color] = {
	Saplings.BIRCH: Color(0.95, 0.93, 0.7),
	Saplings.ROWAN: Color(1.0, 0.36, 0.2),
	Saplings.HAWTHORN: Color(0.5, 0.82, 0.3),
	Saplings.WILLOW: Color(0.35, 0.8, 0.85),
}


## Something standing in the world that she can break.
class Raised:
	extends RefCounted
	var what: StringName
	var node: Node3D

	func stands() -> bool:
		return is_instance_valid(node) and not node.is_queued_for_deletion()


var gt: SaplingsTuning = load("res://data/tuning/saplings.tres")
var grove := Saplings.new()
var raised: Array[Raised] = []
var treant: Treant
var _walkers: Dictionary = {}
var _last_foe: EnemyBase
var _scratch: float = 0.0
var _changed: bool = false


func _class_ready() -> void:
	super()
	grove = Saplings.new(_limit(), gt.seconds, gt.return_seconds)
	grove.refill()
	# Anything that swears a vow for her grows that tree instead.
	slate.changed.connect(_vow_to_sapling)


func apply_loadout(l: Loadout) -> void:
	if not _changed:
		_changed = true
		for file: String in gt.changes:
			var a := (pool[file] as AbilityData).duplicate() as AbilityData
			for property: String in gt.changes[file]:
				a.set(property, gt.changes[file][property])
			a.pattern_names = {}
			if gt.grows.has(a.id):
				a.carves_rune = gt.grows[a.id]
			pool[file] = a
	super(l)


func _on_loadout_applied() -> void:
	super()
	grove.limit = _limit()


func _limit() -> int:
	return gt.arms_limit if has_passive(&"deep_pouch") else gt.limit


func help_notes() -> String:
	return """Spells grow saplings. They walk with you, the oldest acts first
Raise a circle, a pillar or a wall, and Shatter it to set off every sapling near it
5 saplings can become a treant"""


func yard_hint() -> String:
	return "Spells grow saplings that walk with you. Raise a Flower Circle, then Shatter it: every sapling near it acts. 5 saplings become a treant."


# ---------------------------------------------------------------- hooks of the normal class

func can_spend() -> bool:
	return true


func built_word() -> String:
	return "sapling"


func rune_carved_by(_a: AbilityData) -> StringName:
	return &""


func rune_letter(r: StringName) -> String:
	return "W" if r == Saplings.WILLOW else super(r)


func rune_color(r: StringName) -> Color:
	return KIND_COLORS.get(r, Color.GRAY)


func extra_resource_text() -> String:
	return ""


func meter_lines() -> Array[String]:
	return ["Healing: %d   HPS: %d" % [int(meter_heal_total), int(meter_hps())]]


func _vow_to_sapling() -> void:
	if slate.is_empty():
		return
	for r in slate.spend():
		grow(r)


## The third hit grows a Birch or a Hawthorn, whichever she has fewer of (FS15).
func weapon_string_done(target: EnemyBase) -> void:
	_last_foe = target
	grow(Saplings.BIRCH if grove.count(Saplings.BIRCH) < grove.count(Saplings.HAWTHORN) else Saplings.HAWTHORN)


func _on_dealt_damage(hit: HitInfo, target: EnemyBase) -> void:
	super(hit, target)
	if not target.is_dead:
		_last_foe = target


func zone_of(a: AbilityData) -> AbilityZone:
	if a.id == &"cairn_burst":
		return null
	return super(a)


func slot_highlighted(a: AbilityData) -> bool:
	match a.id:
		&"walking_grove":
			return grove.list.size() >= gt.treant_cost
		&"cairn_burst":
			var thing := _aimed_thing()
			return thing != null and grove.list.any(func(s: Saplings.Sapling) -> bool: return place_of(s).distance_to(thing.node.global_position) <= gt.break_radius)
	return super(a)


func _check_use(a: AbilityData, target: EnemyBase) -> String:
	match a.id:
		&"cairn_burst", &"wayfinder_stone":
			return "" if _aimed_thing() != null else "You have raised nothing to use"
		&"walking_grove":
			return "" if grove.list.size() >= gt.treant_cost else "You need %d saplings" % gt.treant_cost
		&"grind":
			return "" if grove.list.size() >= 2 else "You need 2 saplings"
	return super(a, target)


func _class_process(delta: float) -> void:
	pebbles = pebble_cap()
	dust = dust_cap()
	super(delta)
	grove.let_go()
	grove.tick(delta, gt.quick_return if has_passive(&"swift_sling") else 1.0)
	raised = raised.filter(func(r: Raised) -> bool: return r.stands())
	for r in raised:
		if r.what == WALL:
			for e in player.targeting.alive_enemies():
				if not e.is_boss and (r.node as HawthornHedge).touches(e.global_position):
					e.auras.apply(&"slowed", 1.0, gt.wall_slow)
	_scratch -= delta
	if _scratch <= 0.0:
		_scratch = gt.hawthorn_scratch_seconds
		for s in grove.list.duplicate():
			if s.kind == Saplings.HAWTHORN and s.host is EnemyBase:
				deal_damage(s.host as EnemyBase, gt.hawthorn_scratch * s.power, &"nature", ability(&"thorn_sling"), "Hawthorn")
	_show_saplings(delta)


func on_player_died() -> void:
	super()
	_clear_world()


func reset_for_respawn() -> void:
	super()
	_clear_world()


func _clear_world() -> void:
	for r in raised:
		if r.stands():
			_remove(r)
	raised.clear()
	grove.refill()
	if is_instance_valid(treant):
		treant.queue_free()


# ---------------------------------------------------------------- saplings (FS14, FS16)

func grow(kind: StringName, host: Node3D = null) -> void:
	if host == null and kind in [Saplings.HAWTHORN, Saplings.WILLOW] and is_instance_valid(_last_foe) and not _last_foe.is_dead:
		host = _last_foe
	grove.grow(kind, host)
	var at := host.global_position if host != null else player.global_position
	Fx.spray(player.get_parent(), at + Vector3(0, 0.4, 0), KIND_COLORS[kind], 12, 3.5)


## Where a sapling is: with whoever it sits on, or with you.
func place_of(s: Saplings.Sapling) -> Vector3:
	return s.host.global_position if is_instance_valid(s.host) else player.global_position


## Uses saplings at a place, one after another from the oldest.
func _set_off(used: Array[Saplings.Sapling], at: Vector3, power: float = 1.0) -> void:
	for s in used:
		_act(s, at, power)
		# Sacred Grove: it grows back at once.
		if in_grove_form():
			grove.grow(s.kind)


func _act(s: Saplings.Sapling, at: Vector3, power: float) -> void:
	var parent := player.get_parent()
	var tint := KIND_COLORS[s.kind]
	var from := place_of(s) + Vector3(0, 1.0, 0)
	power *= s.power * (gt.arms_power if has_passive(&"deep_pouch") else 1.0)
	match s.kind:
		Saplings.BIRCH:
			var who := lowest_health_friend()
			if who.global_position.distance_to(at) > gt.birch_reach:
				who = player
			Fx.streak(parent, from, unit_center(who), tint, 0.07, 0.3)
			Fx.spray(parent, unit_center(who), tint, 16, 4.0)
			heal_unit(who, gt.birch_heal * power)
		Saplings.ROWAN:
			var who: Node3D = s.host if s.host != null and not s.host is EnemyBase else lowest_health_friend()
			Fx.streak(parent, from, unit_center(who), tint, 0.07, 0.3)
			Fx.ring(parent, who.global_position, tint, 1.4, 0.4)
			var size := gt.rowan_shield * power
			if has_passive(&"rowans_shelter") and unit_health_fraction(who) < lt.rowan_shelter_threshold:
				size *= lt.rowan_shelter_multiplier
			add_shield(who, size)
		Saplings.HAWTHORN:
			var foe := _foe_for(s, at)
			if foe == null:
				return
			Fx.streak(parent, from, foe.center(), tint, 0.07, 0.3)
			Fx.spikes(parent, foe.global_position, Color(0.25, 0.4, 0.15), foe.body_radius + 0.7, 9, 1.5)
			foe.apply_dot(&"sapling_thorns", self, ability(&"thorn_sling"), gt.hawthorn_bleed * power, 1.0, gt.hawthorn_bleed_seconds, &"nature")
			if not foe.is_boss:
				foe.auras.apply(&"rooted", gt.hawthorn_root)
			deal_damage(foe, gt.hawthorn_hit * power, &"nature", ability(&"thorn_sling"), "Hawthorn")
		Saplings.WILLOW:
			var foe := _foe_for(s, at, true)
			if foe == null:
				return
			Fx.streak(parent, from, foe.center(), tint, 0.07, 0.3)
			Fx.ring(parent, foe.global_position, tint, foe.body_radius + 1.0, 0.4)
			if foe.is_casting():
				interrupt_target(foe)
			weaken(foe, gt.willow_weaken * power, gt.willow_weaken_seconds)
			deal_damage(foe, gt.willow_hit * power, &"nature", ability(&"stones_silence"), "Willow")


## The enemy it sits on, or the nearest one. A Willow would rather stop a cast.
func _foe_for(s: Saplings.Sapling, at: Vector3, casters_first: bool = false) -> EnemyBase:
	if s.host is EnemyBase and not (s.host as EnemyBase).is_dead:
		return s.host as EnemyBase
	var near := enemies_within(at, gt.act_reach)
	near.sort_custom(func(x: EnemyBase, y: EnemyBase) -> bool: return x.global_position.distance_squared_to(at) < y.global_position.distance_squared_to(at))
	if casters_first:
		for e in near:
			if e.is_casting() and e.cast_interruptible:
				return e
	return near[0] if not near.is_empty() else null


func _show_saplings(delta: float) -> void:
	for s: Saplings.Sapling in _walkers.keys():
		if not s in grove.list:
			(_walkers[s] as SaplingWalker).leave()
			_walkers.erase(s)
	var walking := 0
	for i in grove.list.size():
		var s := grove.list[i]
		if not _walkers.has(s):
			var w := SaplingWalker.new().setup(s.kind)
			player.get_parent().add_child(w)
			w.global_position = place_of(s)
			_walkers[s] = w
		var seat := 0
		if is_instance_valid(s.host):
			for other in grove.list.slice(0, i):
				seat += 1 if other.host == s.host else 0
		(_walkers[s] as SaplingWalker).follow(player, s, walking if s.host == null else seat, delta)
		walking += 1 if s.host == null else 0


# ---------------------------------------------------------------- things she raises (FS17)

func max_raised() -> int:
	return gt.raised_limit + (1 if has_passive(&"elder_grove") else 0)


func _raise(what: StringName, node: Node3D) -> void:
	raised = raised.filter(func(r: Raised) -> bool: return r.stands())
	while raised.size() >= max_raised():
		_remove(raised.pop_front())
	var r := Raised.new()
	r.what = what
	r.node = node
	raised.append(r)


func _remove(r: Raised) -> void:
	if r.node is GroundZone:
		(r.node as GroundZone).end()
	else:
		r.node.queue_free()


## The raised thing nearest to where you aim.
func _aimed_thing() -> Raised:
	var at := player.targeting.ground_point(35.0)
	var best: Raised = null
	for r in raised:
		if r.stands() and (best == null or r.node.global_position.distance_squared_to(at) < best.node.global_position.distance_squared_to(at)):
			best = r
	return best


func _flower_circle(a: AbilityData) -> void:
	var zone := GroundZone.new()
	zone.radius = a.radius
	zone.duration = a.buff_duration
	zone.pulse_seconds = 1.0
	zone.color = Color(1.0, 0.75, 0.85)
	zone.on_pulse = _circle_pulse
	place_zone(zone, a, cast_point)
	zone.add_child(SaplingWalker.flowers(a.radius))
	_raise(CIRCLE, zone)
	Fx.ring(player.get_parent(), cast_point, zone.color, a.radius, 0.5)
	Fx.sound(player.get_parent(), "roots", cast_point, -4.0)


func _circle_pulse(z: GroundZone) -> void:
	for u in _living_friends_within(z.global_position, z.radius):
		heal_unit(u, gt.circle_heal, false)


func _stone_pillar(a: AbilityData) -> void:
	# Never inside yourself.
	var away := cast_point - player.global_position
	away.y = 0.0
	if away.length() < 2.0:
		cast_point += (player.facing() if away.length() < 0.1 else away.normalized()) * (2.0 - away.length())
	var zone := GroundZone.new()
	zone.radius = a.radius
	zone.duration = a.buff_duration
	zone.pulse_seconds = gt.pillar_pulse
	zone.color = Color(0.7, 0.85, 0.6)
	zone.on_pulse = _pillar_pulse
	place_zone(zone, a, cast_point)
	zone.add_child(SaplingWalker.pillar())
	_raise(PILLAR, zone)
	Fx.spray(player.get_parent(), cast_point, Fx.STONE_COLOR.darkened(0.3), 24, 7.0, true)
	Fx.sound(player.get_parent(), "boulder", cast_point)


func _pillar_pulse(z: GroundZone) -> void:
	for e in enemies_within(z.global_position, z.radius):
		deal_damage(e, gt.pillar_hit, &"stone", ability(&"raise_ogham_stone"))


## A stomp that reaches something she raised: it answers, and doesn't break (FS19).
func _answer(r: Raised) -> void:
	match r.what:
		WALL:
			var wall := r.node as HawthornHedge
			wall.stretch(gt.wall_grows)
			wall.time_left += 2.0
		_:
			var z := r.node as GroundZone
			if z.on_pulse.is_valid():
				z.on_pulse.call(z)
			Fx.ring(player.get_parent(), z.global_position, z.color, z.radius, 0.4)


func _shatter() -> void:
	var thing := _aimed_thing()
	if thing == null:
		return
	var broken: Array[Raised] = [thing]
	if has_passive(&"ley_line"):
		var near: Raised = null
		for r in raised:
			if r != thing and r.stands() and (near == null or r.node.global_position.distance_to(thing.node.global_position) < near.node.global_position.distance_to(thing.node.global_position)):
				near = r
		if near != null:
			broken.append(near)
	for r in broken:
		_break(r)


func _break(r: Raised) -> void:
	var parent := player.get_parent()
	var at := r.node.global_position
	var shatter := ability(&"cairn_burst")
	raised.erase(r)
	_remove(r)
	Fx.ring(parent, at, Color(0.8, 1.0, 0.6), gt.break_radius, 0.5)
	Fx.spray(parent, at + Vector3(0, 0.8, 0), Fx.STONE_COLOR, 30, 9.0, true)
	Fx.sound(parent, "boulder", at)
	if r.what in [CIRCLE, RING]:
		for u in _living_friends_within(at, gt.break_radius):
			heal_unit(u, gt.break_heal)
	else:
		for e in enemies_within(at, gt.break_radius):
			deal_damage(e, gt.break_hit, &"stone", shatter)
	var used := grove.take(grove.limit, func(s: Saplings.Sapling) -> bool: return place_of(s).distance_to(at) <= gt.break_radius)
	_set_off(used, at, gt.ring_power if r.what == RING else 1.0)


# ---------------------------------------------------------------- spells

func _execute_ability(a: AbilityData, target: EnemyBase) -> void:
	var kind: StringName = gt.grows.get(a.id, &"")
	match a.id:
		&"seed_pebble":
			_flower_circle(a)
			grow(kind)
		&"raise_ogham_stone":
			_stone_pillar(a)
			grow(kind)
		&"hawthorn_hedge":
			super(a, target)
			_raise(WALL, hedges.back())
			grow(kind, _nearest_foe(cast_point))
		&"grove_circle":
			super(a, target)
			_raise(RING, _grove)
			for k in Saplings.KINDS:
				grow(k)
		&"dust_scatter":
			super(a, target)
			heal_unit(player, a.heal * 0.5)
			var who := lowest_health_friend()
			grow(kind, null if who == player else who)
		&"thorn_sling":
			_thorn_cone(a)
		&"rowan_ward":
			super(a, target)
			var friend := player.targeting.first_on_line(a.max_range, st.shot_width, true, false)
			grow(kind, friend if friend is TrainingAlly else null)
		&"root_sweep":
			super(a, target)
			for e in enemies_within(player.global_position, a.radius):
				e.auras.apply(&"slowed", gt.stomp_slow_seconds, gt.stomp_slow)
			Fx.sound(player.get_parent(), "roots", player.global_position, -3.0)
			grow(kind, _nearest_foe(player.global_position))
		&"stones_silence":
			_last_foe = null
			super(a, target)
			_use_willow()
		&"rootbind":
			super(a, target)
			var held := player.targeting.first_on_line(a.max_range, st.shot_width, false, true) as EnemyBase
			if held != null and grove.on(held, Saplings.HAWTHORN) != null:
				held.apply_dot(&"sapling_thorns", self, ability(&"thorn_sling"), gt.hawthorn_bleed, 1.0, gt.hawthorn_bleed_seconds, &"nature")
		&"wayfinder_stone":
			player.global_position = _aimed_thing().node.global_position + Vector3(1.6, 0.3, 0)
			Fx.spray(player.get_parent(), player.center(), Fx.NATURE_COLOR, 20, 5.0)
		&"grind":
			var s := grove.graft()
			if s != null:
				Fx.ring(player.get_parent(), place_of(s), KIND_COLORS[s.kind], 1.6, 0.4)
		&"blackthorn_staff":
			_antler_rush(a)
		&"cairn_burst":
			_shatter()
		&"menhir_shot":
			_stone_throw(a)
		&"thornquake":
			_quake(a)
		&"walking_grove":
			_oathtree(a)
		_:
			super(a, target)


func _nearest_foe(at: Vector3) -> EnemyBase:
	var s := Saplings.Sapling.new()
	return _foe_for(s, at)


func _thorn_cone(a: AbilityData) -> void:
	var fwd := player.facing()
	var hit := enemies_in_cone(a.max_range, a.cone_angle_degrees)
	for i in 4:
		Fx.spikes(player.get_parent(), player.global_position + fwd * (2.5 + i * 3.2), Color(0.25, 0.4, 0.15), 0.8 + i * 0.7, 5 + i * 2, 1.4)
	Fx.sound(player.get_parent(), "roots", player.global_position, -3.0)
	for e in hit:
		deal_damage(e, a.damage, a.school, a)
	if hit.is_empty():
		grove.grow(Saplings.HAWTHORN)
	else:
		grow(Saplings.HAWTHORN, hit[0] if not hit[0].is_dead else null)


## Stone's Silence with a Willow already sitting there.
func _use_willow() -> void:
	if not is_instance_valid(_last_foe):
		return
	var foe := _last_foe
	var s := grove.on(foe, Saplings.WILLOW)
	if s == null:
		return
	grove.list.erase(s)
	_act(s, foe.global_position, 1.0)
	if not foe.is_boss and not foe.is_dead:
		foe.auras.apply(&"stunned", gt.willow_silence)


func _stone_throw(a: AbilityData) -> void:
	var who := _menhir_target(a)
	if who == null:
		return
	var at := who.global_position
	Fx.hurl(player.get_parent(), &"stone", player.hand_position(), unit_center(who), Fx.STONE_COLOR, 0.2, 1.4)
	Fx.ring(player.get_parent(), at, a.color, a.radius, 0.45)
	Fx.sound(player.get_parent(), "boulder", at)
	for e in enemies_within(at, a.radius):
		deal_damage(e, gt.menhir_hit * (1.0 if e == who else 0.5), a.school, a)
	var used := grove.take(gt.menhir_count)
	for s in used:
		# It rode on the stone, so it is where the stone is.
		s.host = who
	_set_off(used, at)


func _quake(a: AbilityData) -> void:
	var at := player.global_position
	Fx.spikes(player.get_parent(), at, a.color, a.radius, 18, 2.0)
	Fx.ring(player.get_parent(), at, a.color, a.radius, 0.4)
	Fx.sound(player.get_parent(), "slam", at)
	for e in enemies_within(at, a.radius):
		deal_damage(e, gt.quake_hit, a.school, a)
	_set_off(grove.take(gt.quake_count, func(s: Saplings.Sapling) -> bool: return place_of(s).distance_to(at) <= gt.quake_answer_reach), at)
	for r in raised:
		if r.stands() and r.node.global_position.distance_to(at) <= gt.quake_answer_reach:
			_answer(r)


## FS19: antlers down, the first enemy goes with her. Into a pillar or a wall, and it is stunned.
func _antler_rush(a: AbilityData) -> void:
	var from := player.global_position
	var dir := player.facing()
	var hit := enemies_on_line(from, dir, a.max_range, 1.0)
	var foe := hit[0] if not hit.is_empty() else null
	var far := clear_length(from, dir, a.max_range) - 1.0 if foe == null else maxf(0.0, (foe.global_position - from).dot(dir) - foe.body_radius - 1.0)
	player.dash(dir, far, a.dash_seconds)
	Fx.sound(player.get_parent(), "roots", from, -3.0)
	if foe == null:
		return
	get_tree().create_timer(a.dash_seconds, false).timeout.connect(func() -> void:
		if player.is_dead or not is_instance_valid(foe) or foe.is_dead:
			return
		Fx.ring(player.get_parent(), foe.global_position, a.color, 2.0, 0.3)
		Fx.sound(player.get_parent(), "slam", foe.global_position, -3.0)
		var start := foe.global_position
		var end := start + dir * gt.rush_push
		var wall := _something_between(start, end)
		if not foe.is_boss:
			if wall != Vector3.INF:
				end = wall - dir * (foe.body_radius + 0.8)
				foe.auras.apply(&"stunned", gt.rush_stun)
			foe.pull_toward(end, 0.7)
		deal_damage(foe, gt.rush_hit * (gt.rush_boss_bonus if foe.is_boss else 1.0), a.school, a)
		if wall != Vector3.INF:
			# It was hit hard already, so what sits on it goes off now.
			_set_off(grove.take(grove.limit, func(s: Saplings.Sapling) -> bool: return s.host == foe), start)
		if not foe.is_dead:
			grow(gt.grows[a.id], foe))


## Where a push from one point to another meets something she raised that stands in the way.
func _something_between(from: Vector3, to: Vector3) -> Vector3:
	for r in raised:
		if not r.stands():
			continue
		if r.what == PILLAR:
			var c := Geometry3D.get_closest_point_to_segment(r.node.global_position, from, to)
			if c.distance_to(r.node.global_position) < 1.6:
				return c
		elif r.what == WALL:
			var ends := (r.node as HawthornHedge).ends()
			var c := Geometry3D.get_closest_points_between_segments(from, to, ends[0], ends[1])
			if c[0].distance_to(c[1]) < 1.0:
				return c[0]
	return Vector3.INF


func _oathtree(a: AbilityData) -> void:
	for s in grove.take(gt.treant_cost):
		Fx.streak(player.get_parent(), place_of(s) + Vector3(0, 1, 0), player.center() + player.facing() * 3.0, KIND_COLORS[s.kind], 0.1, 0.5)
		if in_grove_form():
			grove.grow(s.kind)
	if is_instance_valid(treant):
		treant.queue_free()
	treant = Treant.new()
	treant.combat = self
	treant.ability = a
	treant.left = gt.treant_seconds
	player.get_parent().add_child(treant)
	treant.global_position = player.global_position + player.facing() * 3.0 + player.global_basis.x * 1.5
	Fx.ring(player.get_parent(), treant.global_position, Fx.NATURE_COLOR, 4.0, 0.7)
	Fx.spray(player.get_parent(), treant.global_position, Fx.NATURE_COLOR, 40, 8.0)
	Fx.sound(player.get_parent(), "roots", treant.global_position)
	Game.log_text("The Oathtree walks with you.")
