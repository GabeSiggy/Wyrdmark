class_name StormChargesCombat
extends StormcallerCombat
## TRIAL: the Stormcaller with water and lightning charges on each enemy instead of the three vow
## slots (specs/four-spells FS7 to FS12). Only the four-spell trial makes this one; everything not
## named here is the normal Stormcaller. Rules: StormCharges. Numbers: data/tuning/storm_charges.tres.

var ct: StormChargesTuning = load("res://data/tuning/storm_charges.tres")
## What came back after a kill. Each next spell puts one of these on what it hits.
var orbit := StormCharges.new()
## Enemy -> StormCharges.
var _on_enemies: Dictionary = {}
## Enemy or you -> the charges drawn circling them.
var _rings: Dictionary = {}
var _normal_pool: Dictionary = {}
## Who the spell being cast right now has hit, in order.
var _hits: Array[EnemyBase] = []
var _casting_now: bool = false
## The weapon repeats the element of your last spell (FS4).
var _last_kind: StringName = StormCharges.LIGHTNING
var _punches: int = 0
var _zaps: Dictionary = {}
## Storm Mantle: answers left, and when the next one may come.
var mantle_answers: int = 0
var _mantle_steady: bool = false
var _next_answer: float = 0.0


func _class_ready() -> void:
	super._class_ready()
	orbit.limit = ct.returned
	player.damaged.connect(_answer_attack)
	# Anything else in the game that swears a vow for you gives a circling charge.
	slate.changed.connect(_vow_to_charge)


func apply_loadout(l: Loadout) -> void:
	if _normal_pool.is_empty():
		_normal_pool = pool.duplicate()
		for file: String in ct.tooltips:
			var a := (pool[file] as AbilityData).duplicate() as AbilityData
			a.tooltip = ct.tooltips[file]
			a.pattern_names = {}
			pool[file] = a
	super.apply_loadout(l)


func help_notes() -> String:
	return """Spells put water and lightning charges on enemies
Spend them whenever you like: each one counts, and 6 do something extra"""


# ---------------------------------------------------------------- the charges

static func kind_of(vow: StringName) -> StringName:
	return StormCharges.WATER if vow == &"tide" else StormCharges.LIGHTNING


static func color_of(kind: StringName) -> Color:
	return Fx.WATER_COLOR if kind == StormCharges.WATER else Fx.LIGHTNING_COLOR


## The charges on an enemy (an empty set if there are none).
func charges_on(e: EnemyBase) -> StormCharges:
	return _on_enemies.get(e, null) if _on_enemies.has(e) else StormCharges.new(ct.limit)


## FS7: puts charges on an enemy. What doesn't fit fills Static.
func build(e: EnemyBase, kind: StringName, n: int) -> void:
	if e == null or not is_instance_valid(e) or e.is_dead or n <= 0:
		return
	if not _on_enemies.has(e):
		_on_enemies[e] = StormCharges.new(ct.limit)
		if not e.died.is_connected(_on_charged_died):
			e.died.connect(_on_charged_died)
	var c := _on_enemies[e] as StormCharges
	var extra := c.add(kind, n, ct.seconds)
	if extra > 0 and has_passive(&"static"):
		static_stacks = mini(lt.static_max_stacks, static_stacks + extra * ct.static_per_extra)
	if c.water > 0:
		_soak(e)
	_show_ring(e, c)


## A spell that builds: with Waterspout and Thunderbird Form counted in.
func _build_by_spell(e: EnemyBase, kind: StringName, n: int) -> void:
	if e.is_dead:
		return
	build(e, kind, n + (1 if e.auras.has(&"lifted") else 0))
	if player.auras.has(&"thunderbird_form"):
		build(e, StormCharges.LIGHTNING if kind == StormCharges.WATER else StormCharges.WATER, 1)


func _spend_from(e: EnemyBase) -> StormCharges:
	return charges_on(e).take(has_maelstrom())


## After a kill up to three charges come back to you (FS10).
func _on_charged_died(e: EnemyBase) -> void:
	var c := charges_on(e)
	if c.total() > 0:
		c.trim(ct.returned)
		_to_orbit(c)
		if player.global_position.distance_to(e.global_position) < 40.0:
			Fx.lightning(player.get_parent(), e.center(), player.center(), color_of(StormCharges.WATER if c.water > c.lightning else StormCharges.LIGHTNING), 0.06)
	_forget(e)


func _to_orbit(c: StormCharges) -> void:
	orbit.add(StormCharges.WATER, c.water, ct.returned_seconds)
	orbit.add(StormCharges.LIGHTNING, c.lightning, ct.returned_seconds)


func _forget(e: Variant) -> void:
	_on_enemies.erase(e)
	_zaps.erase(e)
	var ring: Variant = _rings.get(e)
	_rings.erase(e)
	if is_instance_valid(ring):
		(ring as Node).queue_free()


func _show_ring(who: Node3D, c: StormCharges) -> void:
	if not is_instance_valid(_rings.get(who)):
		var e := who as EnemyBase
		_rings[who] = ChargeRing.new()
		(_rings[who] as ChargeRing).setup(e.body_height + 0.9 if e != null else 0.85, clampf(e.body_radius, 0.6, 2.5) if e != null else 0.95, 1.0 if e != null else 0.4)
		who.add_child(_rings[who])
	(_rings[who] as ChargeRing).show_charges(c)


func _vow_to_charge() -> void:
	if slate.is_empty():
		return
	for r in slate.spend():
		# Thunderbird Form already adds its own charges here.
		if not _casting_now:
			orbit.add(kind_of(r), 1, ct.returned_seconds)


func _class_process(delta: float) -> void:
	super._class_process(delta)
	orbit.tick(delta)
	if orbit.total() > 0 or _rings.has(player):
		_show_ring(player, orbit)
	for e: Variant in _on_enemies.keys():
		if not is_instance_valid(e):
			_forget(e)
			continue
		var foe := e as EnemyBase
		var c := _on_enemies[e] as StormCharges
		if not foe.auras.has(&"lifted"):
			c.tick(delta)
		# One thing to look at: wet means it has water charges (FS7).
		if c.water == 0 and foe.auras.has(&"soaked") and downpour_at(foe.global_position) == null:
			foe.auras.remove(&"soaked")
		if c.total() == 0:
			_forget(e)
		else:
			_show_ring(foe, c)
	if mantle_answers > 0 and not player.auras.has(&"storm_mantle"):
		mantle_answers = 0


func reset_for_respawn() -> void:
	super.reset_for_respawn()
	for e: Variant in _on_enemies.keys():
		_forget(e)
	orbit.take()
	mantle_answers = 0


# ---------------------------------------------------------------- hooks of the normal class

## No minimum, and never empty (FS8).
func can_spend() -> bool:
	return true


func built_word() -> String:
	return "charge"


func rune_display_name(r: StringName) -> String:
	return String(kind_of(r)).capitalize()


func rune_carved_by(_a: AbilityData) -> StringName:
	return &""


func weapon_string_done(target: EnemyBase) -> void:
	build(target, _last_kind, 1)


func haste() -> float:
	return super.haste() + player.auras.value(&"storm_haste")


func ignores_knockback() -> bool:
	return _mantle_steady and player.auras.has(&"storm_mantle")


func zone_of(a: AbilityData) -> AbilityZone:
	match a.id:
		&"call_the_thunderhead", &"hammerfall":
			var t := player.targeting.resolve_enemy()
			if t == null or not charges_on(t).is_full():
				return null
			return AbilityZone.circle(ct.thunderhead_radius if a.id == &"call_the_thunderhead" else ct.hammerfall_radius, AbilityZone.Anchor.TARGET)
		&"hanging_storm":
			return AbilityZone.circle(a.radius, AbilityZone.Anchor.TARGET)
	return super(a)


## A spender lights up when the enemy you aim at is full.
func slot_highlighted(a: AbilityData) -> bool:
	if a.is_spender() and a.id != &"hanging_storm":
		var t := player.targeting.resolve_enemy()
		return t != null and charges_on(t).is_full()
	return super(a)


func _on_dealt_damage(hit: HitInfo, target: EnemyBase) -> void:
	super(hit, target)
	if _casting_now and not target in _hits:
		_hits.append(target)
	if hit.ability_id == &"ball_lightning":
		_zaps[target] = int(_zaps.get(target, 0)) + 1
		if int(_zaps[target]) % ct.ball_zaps == 0:
			_build_by_spell(target, StormCharges.LIGHTNING, ct.builds[&"ball_lightning"])
	if hit.is_crit and hit.is_small and hit.school == &"lightning" and hit.ability_id != &"" and has_passive(&"stormborn"):
		build(target, StormCharges.LIGHTNING, 1)


func _execute_ability(a: AbilityData, target: EnemyBase) -> void:
	_hits.clear()
	var wet_before: Array[EnemyBase] = []
	if a.id == &"breaker":
		wet_before = enemies_within(player.global_position, a.radius).filter(func(e: EnemyBase) -> bool: return e.is_soaked())
	_casting_now = true
	match a.id:
		&"call_the_thunderhead":
			_call_the_thunderhead(a, target)
		&"thunderclap":
			_thunderclap(a, target)
		&"fog_bank":
			super(a, target)
			_gather()
		&"downpour":
			super(a, target)
			_rain_builds(downpours.back())
		&"riptide":
			super(a, target)
			for e in _near_trail():
				_build_by_spell(e, StormCharges.WATER, 1)
		_:
			super(a, target)
	_casting_now = false
	if ct.builds.has(a.id):
		_last_kind = kind_of(a.carves_rune)
		if not a.id in [&"downpour", &"ball_lightning"]:
			_build_on_hits(a, target, wet_before)
	_release_orbit(a, target)


func _build_on_hits(a: AbilityData, target: EnemyBase, wet_before: Array[EnemyBase]) -> void:
	var n: int = ct.builds[a.id]
	match a.id:
		&"drench":
			n += 1 if charges_on(target).lightning > 0 else 0
		&"thunder_fist":
			_punches += 1
			n += 1 if _punches % 3 == 0 else 0
	for e in _hits:
		if e.is_dead:
			continue
		if a.chain_targets > 0 and e != target:
			# Lightning that jumped here only leaves a charge with Conductor.
			if has_passive(&"conductor"):
				_build_by_spell(e, StormCharges.LIGHTNING, 1)
			continue
		_build_by_spell(e, _last_kind, n + (1 if e in wet_before else 0))


## FS10: each spell puts one of the charges that circle you on the first enemy it hit.
func _release_orbit(a: AbilityData, target: EnemyBase) -> void:
	if orbit.total() == 0 or a.is_spender():
		return
	var e := target if target != null and not target.is_dead else null
	for h in _hits:
		if e == null and not h.is_dead:
			e = h
	if e != null and not charges_on(e).is_full():
		build(e, orbit.take_one(), 1)


func _rain_builds(rain: GroundZone) -> void:
	var soak := rain.on_pulse
	var beat := [0]
	rain.on_pulse = func(z: GroundZone) -> void:
		soak.call(z)
		if beat[0] % ct.downpour_pulses == 0:
			for e in enemies_within(z.global_position, z.radius):
				_build_by_spell(e, StormCharges.WATER, ct.builds[&"downpour"])
		beat[0] += 1


func _near_trail() -> Array[EnemyBase]:
	var out: Array[EnemyBase] = []
	for e in player.targeting.alive_enemies():
		var p := Geometry3D.get_closest_point_to_segment(e.global_position, riptide_trail["start"], riptide_trail["end"])
		if p.distance_to(e.global_position) < RIPTIDE_REACH:
			out.append(e)
	return out


func _thunderclap(a: AbilityData, target: EnemyBase) -> void:
	var was_casting := target.is_casting()
	super._execute_ability(a, target)
	if was_casting and not target.is_casting() and not target.is_dead:
		_build_by_spell(target, StormCharges.LIGHTNING, 1)


## Fog Bank: up to three charges come back from the enemies nearest to you.
func _gather() -> void:
	for e in _charged_within(ct.mantle_reach):
		while orbit.total() < ct.returned and charges_on(e).total() > 0:
			orbit.add(charges_on(e).take_one(), 1, ct.returned_seconds)


## Enemies with your charges, the nearest first.
func _charged_within(reach: float) -> Array[EnemyBase]:
	var near := enemies_within(player.global_position, reach).filter(func(e: EnemyBase) -> bool: return charges_on(e).total() > 0)
	near.sort_custom(func(x: EnemyBase, y: EnemyBase) -> bool:
		return x.global_position.distance_squared_to(player.global_position) < y.global_position.distance_squared_to(player.global_position))
	return near


# ---------------------------------------------------------------- spenders (FS8, FS9)

func _damage_for(id: StringName, charges: int) -> float:
	var v: Vector2 = ct.spend[id]
	return v.x + v.y * charges


## FS9: the other element you used makes you faster: water your feet, lightning your casting.
func _other_element(spent: StormCharges, main: StringName) -> void:
	if main == StormCharges.LIGHTNING and spent.water > 0:
		player.auras.apply(&"storm_rush", ct.bonus_seconds, ct.speed_per_water * mini(spent.water, ct.limit))
	elif main == StormCharges.WATER and spent.lightning > 0:
		player.auras.apply(&"storm_haste", ct.bonus_seconds, ct.haste_per_lightning * mini(spent.lightning, ct.limit))
	if main == StormCharges.WATER and has_passive(&"tidecaller"):
		heal_unit(player, player.max_health * ct.tidecaller_heal * spent.water, true, false)


static func _main_kind(spent: StormCharges) -> StringName:
	return StormCharges.WATER if spent.water > spent.lightning else StormCharges.LIGHTNING


func _call_the_thunderhead(a: AbilityData, target: EnemyBase) -> void:
	var parent := player.get_parent()
	var spent := _spend_from(target)
	var ground := target.global_position
	var sky := target.center() + Vector3(0, 12, 0)
	Fx.lightning(parent, sky, target.center(), Fx.LIGHTNING_COLOR, 0.1 + 0.04 * spent.total())
	Fx.flash(parent, target.center() + Vector3(0, 2, 0), Fx.LIGHTNING_COLOR, 4.0 + spent.total(), 12.0)
	Fx.ring(parent, ground, Fx.LIGHTNING_COLOR, 3.0, 0.35)
	Fx.spray(parent, target.center(), Fx.LIGHTNING_COLOR, 12 + 4 * spent.total(), 8.0)
	Fx.sound(parent, "thunder", ground)
	deal_damage(target, _damage_for(a.id, spent.lightning), &"lightning", a)
	_other_element(spent, StormCharges.LIGHTNING)
	if spent.is_full():
		Game.log_text("Thunderstorm!")
		for e in enemies_within(ground, ct.thunderhead_radius):
			if e != target and e.can_take_arcs():
				Fx.lightning(parent, e.center() + Vector3(0, 14, 0), e.center(), Color(0.8, 0.9, 1.0), 0.16)
				deal_damage(e, ct.thunderhead_all, &"lightning", a, "Thunderstorm")


func _skyspear(a: AbilityData) -> void:
	var parent := player.get_parent()
	var from := player.global_position
	var dir := player.facing()
	var reach := clear_length(from, dir, a.max_range)
	var end := from + dir * reach
	var hit := enemies_on_line(from, dir, reach, a.radius)
	var spent: Array[StormCharges] = []
	var all := StormCharges.new(ct.limit * maxi(hit.size(), 1))
	var full := false
	for e in hit:
		var s := _spend_from(e)
		spent.append(s)
		all.add(StormCharges.WATER, s.water, 1.0)
		all.add(StormCharges.LIGHTNING, s.lightning, 1.0)
		full = full or s.is_full()
	var main := _main_kind(all)
	var wet := main == StormCharges.WATER
	var tint := color_of(main)
	var tip := end + Vector3(0, 1.2, 0)
	if wet:
		Fx.wave(parent, from, dir, reach, a.radius + 0.6, sp.tidal_bore_seconds)
		Fx.sound(parent, "wave", from)
	else:
		if _eye_cast():
			Net.mirror_fx(&"hurl", [&"spear", player.hand_position(), tip, tint, 0.22, 1.6])
		else:
			Fx.hurl(parent, &"spear", player.hand_position(), tip, tint, 0.22, 1.6)
		_cast_ray(tip, tint, 0.2)
		Fx.flash(parent, player.center() + dir * 2.0, tint, 6.0, 10.0)
		Fx.sound(parent, "thunder", from, -4.0)
	var back: Array[float] = []
	for i in hit.size():
		var amount := _damage_for(a.id, spent[i].count(main))
		back.append(amount * ct.skyspear_return)
		Fx.spray(parent, hit[i].center(), tint, 14, 6.0)
		deal_damage(hit[i], amount, &"water" if wet else &"lightning", a)
		if wet and full and not hit[i].is_dead and not hit[i].is_boss:
			hit[i].pull_toward(end - dir, sp.tidal_bore_seconds)
	_other_element(all, main)
	if full and wet:
		Game.log_text("Tidal Bore!")
	elif full:
		get_tree().create_timer(sp.returning_bolt_delay, false).timeout.connect(_spear_returns.bind(a, hit, back, tip, from))


func _spear_returns(a: AbilityData, hit: Array[EnemyBase], back: Array[float], tip: Vector3, from: Vector3) -> void:
	if player.is_dead:
		return
	Game.log_text("Returning Bolt!")
	Fx.lightning(player.get_parent(), tip, from + Vector3(0, 1.2, 0), Fx.LIGHTNING_COLOR, 0.25)
	Fx.hurl(player.get_parent(), &"spear", tip, from + Vector3(0, 1.2, 0), Fx.LIGHTNING_COLOR, 0.22, 1.6)
	for i in hit.size():
		if is_instance_valid(hit[i]) and not hit[i].is_dead:
			Fx.spray(player.get_parent(), hit[i].center(), Fx.LIGHTNING_COLOR, 12, 6.0)
			deal_damage(hit[i], back[i], &"lightning", a, "Returning Bolt")


func _hammerfall(a: AbilityData, target: EnemyBase) -> void:
	var parent := player.get_parent()
	var spent := _spend_from(target)
	var main := _main_kind(spent)
	var tint := color_of(main)
	var ground := target.global_position
	Fx.lightning(parent, ground + Vector3(0, 13, 0), ground, tint, 0.3)
	Fx.flash(parent, ground + Vector3(0, 1.5, 0), tint, 8.0, 12.0)
	Fx.ring(parent, ground, tint, ct.hammerfall_radius if spent.total() > 1 else 3.0, 0.35)
	Fx.spray(parent, ground + Vector3(0, 0.3, 0), tint, 32, 9.0)
	Fx.spray(parent, ground, Fx.STONE_COLOR.darkened(0.3), 12, 6.0, true)
	Fx.sound(parent, "thunder", ground)
	var near := enemies_within(ground, ct.hammerfall_radius)
	deal_damage(target, _damage_for(a.id, spent.count(main)), main, a)
	_other_element(spent, main)
	for e in near:
		if not e.can_take_arcs():
			continue
		if e != target:
			build(e, StormCharges.WATER, spent.water / 2)
			build(e, StormCharges.LIGHTNING, spent.lightning / 2)
		if spent.is_full() and not e.is_boss and not e.is_dead:
			e.auras.apply(&"stunned", ct.hammerfall_stun)


## The mantle takes charges from everyone close, up to six, the nearest first.
func _storm_mantle(a: AbilityData) -> void:
	var worn := StormCharges.new(ct.limit)
	for e in _charged_within(ct.mantle_reach):
		var from := charges_on(e)
		if not worn.is_full():
			Fx.lightning(player.get_parent(), e.center(), player.center(), color_of(_main_kind(from)), 0.06)
		while not worn.is_full() and from.total() > 0:
			worn.add(from.take_one(), 1, 1.0)
	add_shield(player, ct.mantle_shield_per_water * worn.water)
	mantle_answers = worn.lightning
	_mantle_steady = worn.is_full()
	start_follow_zone(a, player, a.radius, a.buff_duration, func(_z: GroundZone) -> void: pass, &"mantle")
	Fx.ring(player.get_parent(), player.global_position, a.color, a.radius, 0.5)
	Fx.spray(player.get_parent(), player.global_position, Fx.WATER_COLOR, 24, 7.0)
	Fx.sound(player.get_parent(), "wave" if worn.water > worn.lightning else "thunder", player.global_position, -5.0)


func _answer_attack(_amount: float) -> void:
	if mantle_answers <= 0 or now() < _next_answer or player.is_dead:
		return
	var mantle := ability(&"storm_mantle")
	mantle_answers -= 1
	_next_answer = now() + ct.mantle_burst_apart
	Fx.ring(player.get_parent(), player.global_position, Fx.LIGHTNING_COLOR, mantle.radius, 0.3)
	for e in enemies_within(player.global_position, mantle.radius):
		if e.can_take_arcs():
			Fx.lightning(player.get_parent(), player.center(), e.center(), Fx.LIGHTNING_COLOR, 0.07)
			deal_damage(e, ct.mantle_burst, &"lightning", mantle)


## FS11: the cloud spends nothing. Each pulse one charge of the target drips onto everyone below,
## until half of what it had is gone.
func _hanging_storm(a: AbilityData, target: EnemyBase) -> void:
	var drips := [charges_on(target).total() / 2]
	var pulse := func(z: GroundZone) -> void:
		var on := z.follow as EnemyBase
		Fx.lightning(player.get_parent(), z.global_position + Vector3(0, 4.6, 0), on.center(), Fx.LIGHTNING_COLOR, 0.16)
		Fx.spray(player.get_parent(), on.center(), Fx.LIGHTNING_COLOR, 10, 5.0)
		deal_damage(on, ct.hanging_tick, &"lightning", a)
		var below := enemies_within(z.global_position, z.radius).filter(func(e: EnemyBase) -> bool: return e != on and e.can_take_arcs())
		if below.is_empty() or drips[0] <= 0 or charges_on(on).total() == 0:
			return
		drips[0] -= 1
		var kind := charges_on(on).take_one()
		for e: EnemyBase in below:
			build(e, kind, 1)
	start_follow_zone(a, target, a.radius, a.buff_duration, pulse, &"cloud", func() -> Node3D: return _roam_to_next(a))
	Fx.sound(player.get_parent(), "thunder", target.global_position, -6.0)
