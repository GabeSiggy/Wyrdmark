class_name StephensReiverCombat
extends ClassCombat
## Stephen's Reiver, a rough trial class (specs/stephens-reiver). A sniper who aims every shot
## himself: hits in a row build Fury, the fifth puts a Crown on the enemy, and Heartseeker spends it all.
## With two guns (FourSpells.variant "fury") he fights up close and builds Fury from hits given and taken.
## Rules for the row are in ShotRow, numbers in data/tuning/reiver.tres.

## A shot landed or missed, for the mark on the crosshair.
signal shot(landed: bool, weak: bool)

const BLUE := Color(0.35, 0.62, 1.0)
const GUN := "Long Gun"
const TWINS := "Two Guns"
const TRICKS: Array[StringName] = [&"thorns", &"bogfire", &"iron"]
const BOSS_LINE := "Blue. Again."
const DEATH_LINE := "Still not the worst."

var rt: ReiverTuning = load("res://data/tuning/reiver.tres")
var row: ShotRow
## The next changed shots, first one first.
var tricks: Array[StringName] = []
var crowned: EnemyBase
var duel: EnemyBase
## Kills this fight, for Stuck in My Head.
var kills: int = 0
## 0 = eyes, 1 = looking through the stone.
var sight: float = 0.0
var song := ReiverSong.new()
var _aiming := false
var _aim_since: float = 0.0
var _still: float = 0.0
var _cut: int = 0
var _crown: Node3D


func _init() -> void:
	class_id = &"stephens_reiver"


static func two_guns() -> bool:
	return FourSpells.variant == &"fury"


func _class_ready() -> void:
	row = ShotRow.new(rt)
	song.name = "Song"
	add_child(song)


func help_notes() -> String:
	if two_guns():
		return """Hits you give and take build Fury. At full Fury you are Enraged
Spending Fury keeps it going"""
	return """Hits in a row build Fury faster, a miss starts over
Every fifth hit crowns an enemy: Heartseeker loves a crown"""


func yard_hint() -> String:
	if two_guns():
		return "Hold left click up close. Hits you give and take build Fury, and at full Fury you are Enraged. Right click stops a cast. The rack gives you the one long gun back."
	return class_data.yard_hint


# ---------------------------------------------------------------- Fury

func resource_value() -> float:
	return row.fury if row != null else 0.0


func resource_max() -> float:
	return rt.fury_max


func resource_name() -> String:
	return "fury"


func resource_color() -> Color:
	return BLUE


func _set_resource(v: float) -> void:
	if v < row.fury and enraged():
		_rage_on(player.auras.remaining(&"enraged") + rt.rage_extra)
	row.fury = clampf(v, 0.0, rt.fury_max)


func built_word() -> String:
	return "Fury"


func can_spend() -> bool:
	return true


func fury_multiplier() -> float:
	return rt.fools_fury if has_passive(&"fools_courage") and player.health < player.max_health * 0.5 else 1.0


func enraged() -> bool:
	return player.auras.has(&"enraged")


func _rage_on(seconds: float) -> void:
	player.auras.apply(&"enraged", minf(seconds, rt.rage_longest))


func haste() -> float:
	return super.haste() + player.auras.value(&"stephens_day") + (rt.rage_haste if enraged() else 0.0)


## Aiming slows you. Rage and the song in your head make you faster.
func speed_multiplier() -> float:
	return (rt.aim_speed if _aiming else 1.0) * (1.0 + (rt.rage_speed if enraged() else 0.0) + player.auras.value(&"reiver_song"))


func on_damage_taken(amount: float) -> void:
	if two_guns():
		row.add(amount / maxf(player.max_health, 1.0) * 100.0 * rt.fury_per_percent_lost * fury_multiplier())


func absorb_school_damage(amount: float, _school: StringName) -> float:
	if player.auras.has(&"shrug_it_off") and amount >= player.max_health * rt.shrug_heavy:
		player.auras.remove(&"shrug_it_off")
		Fx.ring(player.get_parent(), player.global_position, BLUE, 2.2, 0.4)
		Fx.sound(player.get_parent(), "slam", player.global_position, -4.0)
		Game.log_text("Shrugged it off!")
		return amount * (1.0 - rt.shrug_share)
	return amount


func damage_taken_multiplier() -> float:
	return 1.0 + (rt.duel_take if _duelling() else 0.0)


func _duelling() -> bool:
	return is_instance_valid(duel) and not duel.is_dead and duel.auras.has(&"you_and_me")


func _class_damage_multiplier(target: EnemyBase, _school: StringName) -> float:
	var m := rt.solid_floor if has_passive(&"solid_blue") else 1.0
	return m * (1.0 + rt.duel_deal if _duelling() and target == duel else 1.0)


func crit_multiplier() -> float:
	return rt.solid_crit if has_passive(&"solid_blue") else super.crit_multiplier()


# ---------------------------------------------------------------- the long gun (SR1 to SR4)

func weapon_reach(_normal: float) -> float:
	return rt.twin_reach if two_guns() else rt.gun_reach


func fire_weapon() -> float:
	if two_guns():
		return _cut_or_blast()
	_play(&"thrust")
	var hits := _sight_line(rt.gun_reach, rt.slack)
	var end := _line_end(rt.gun_reach, hits)
	_muzzle(end, "reiver_gun", 0.05, 0.16)
	if hits.is_empty():
		row.miss()
		shot.emit(false, false)
	else:
		_land(hits[0])
	_still = 0.0
	return rt.gun_seconds / (1.0 + haste())


func _land(h: ShotTrace.Hit) -> void:
	var foe := _seen[h.index]
	player.basic.beats += 1
	var amount := rt.gun_damage * (rt.weak_multiplier if h.weak else 1.0)
	if has_passive(&"steady_hands") and _still >= rt.steady_seconds:
		amount *= 1.0 + rt.steady_bonus
	if not tricks.is_empty():
		amount *= _trick(foe)
	var crown := row.hit(h.weak, fury_multiplier())
	deal_damage(foe, amount, &"physical", null, GUN, true)
	shot.emit(true, h.weak)
	if h.weak:
		Fx.sound(player.get_parent(), "reiver_weak", player.global_position, -6.0)
	if crown and not foe.is_dead:
		_give_crown(foe)


## One changed shot. Returns what it does to the damage.
func _trick(foe: EnemyBase) -> float:
	var kind: StringName = tricks.pop_front()
	if tricks.is_empty():
		player.auras.remove(&"trick_rounds")
	var parent := player.get_parent()
	match kind:
		&"thorns":
			Fx.spikes(parent, foe.global_position, Color(0.35, 0.5, 0.2), foe.body_radius + 0.8, 10, 1.3)
			if not foe.is_boss:
				foe.auras.apply(&"rooted", rt.thorn_seconds)
		&"bogfire":
			Fx.spray(parent, foe.center(), Color(0.45, 1.0, 0.6), 20, 5.0)
			foe.apply_dot(&"bogfire", self, ability(&"trick_rounds"), rt.fire_tick, 1.0, rt.fire_ticks, &"fire")
		&"iron":
			Fx.spray(parent, foe.center(), Color(0.8, 0.86, 0.95), 20, 8.0, true)
			for id in rt.iron_breaks:
				foe.auras.remove(id)
			return rt.iron_damage
	return 1.0


func _give_crown(foe: EnemyBase) -> void:
	_drop_crown()
	crowned = foe
	foe.auras.apply(&"crowned", rt.crown_seconds)
	_crown = ReiverKit.crown(foe)
	Fx.ring(player.get_parent(), foe.global_position, BLUE, foe.body_radius + 1.2, 0.5)
	Fx.sound(player.get_parent(), "reiver_crown", player.global_position, -4.0)


func _drop_crown() -> void:
	if is_instance_valid(crowned):
		crowned.auras.remove(&"crowned")
	crowned = null
	if is_instance_valid(_crown):
		_crown.queue_free()


## The enemies the last look down the barrel could see.
var _seen: Array[EnemyBase] = []


## Everything on a straight line from your eye, nearest first, up to the first wall.
func _sight_line(reach: float, slack: float) -> Array[ShotTrace.Hit]:
	var from := _eye()
	var dir := -player.camera.global_basis.z
	reach = _to_wall(from, dir, reach)
	_seen.clear()
	var feet := PackedVector3Array()
	var tall := PackedFloat32Array()
	var wide := PackedFloat32Array()
	for e in player.targeting.alive_enemies():
		if player.targeting.can_see(e) and e.can_tab_to():
			_seen.append(e)
			feet.append(e.global_position)
			tall.append(e.body_height)
			wide.append(e.body_radius)
	return ShotTrace.all(from, dir, reach, feet, tall, wide, slack, rt.weak_from)


func _eye() -> Vector3:
	var at := player.camera.global_position
	var dir := -player.camera.global_basis.z
	# In third person the camera hangs behind you, and nothing behind you can be shot.
	return at + dir * maxf(0.0, (player.center() - at).dot(dir))


func _to_wall(from: Vector3, dir: Vector3, reach: float) -> float:
	var ray := PhysicsRayQueryParameters3D.create(from, from + dir * reach, EnemyBase.LAYER_WORLD)
	var wall := player.get_world_3d().direct_space_state.intersect_ray(ray)
	return reach if wall.is_empty() else from.distance_to(wall["position"])


func _line_end(reach: float, hits: Array[ShotTrace.Hit]) -> Vector3:
	if not hits.is_empty():
		return hits[0].at
	var dir := -player.camera.global_basis.z
	return _eye() + dir * _to_wall(_eye(), dir, reach)


## Smoke, flash and the line of light to where it went.
func _muzzle(end: Vector3, sound_id: String, thick: float, seconds: float) -> void:
	var b := player.camera.global_basis
	var at := player.hand_position()
	if player.first_person:
		at = player.camera.global_position - b.z * 1.1 + b.x * lerpf(0.24, 0.0, sight) - b.y * 0.16
	var parent := player.get_parent()
	Fx.streak(parent, at, end, BLUE.lightened(0.45), thick, seconds)
	Fx.flash(parent, at, Color(1.0, 0.8, 0.5), 3.0, 6.0, 0.08)
	Fx.sound(parent, sound_id, player.global_position, -5.0)
	if player.eye_weapon != null:
		player.eye_weapon.fired()


func _play(pose: StringName) -> void:
	if player.model != null:
		player.model.play_action(pose)
		Net.mirror_fx(&"action", [String(pose)])


# ---------------------------------------------------------------- looking through the stone (SR2)

## Hold to aim. A short tap is the hard hit every class has (four-spells FS13).
func right_button(pressed: bool) -> void:
	if two_guns():
		super(pressed)
	elif pressed:
		_aiming = player.can_act() and GameWindow.open_count == 0
		_aim_since = now()
	else:
		if _aiming and now() - _aim_since < rt.tap_seconds:
			super(true)
		_aiming = false


func zoom_now() -> float:
	return lerpf(1.0, rt.zoom, sight)


# ---------------------------------------------------------------- two guns (SR9)

func _cut_or_blast() -> float:
	var last := _cut == 3
	var found := enemies_in_cone(rt.twin_blast_reach if last else rt.twin_reach, rt.twin_degrees * (0.5 if last else 1.0))
	if found.is_empty():
		_cut = 0
		return 0.1
	_play([&"swing_a", &"swing_b", &"swing_a", &"thrust"][_cut])
	if last:
		_muzzle(found[0].center(), "reiver_twin", 0.14, 0.14)
		Fx.cone(player.get_parent(), player.global_position, player.facing(), rt.twin_degrees * 0.5, rt.twin_blast_reach, BLUE, 0.2)
	elif player.eye_weapon != null:
		player.eye_weapon.fired(_cut)
	player.basic.beats += 1
	row.add(rt.twin_fury * mini(found.size(), 3) * fury_multiplier())
	for e in found:
		deal_damage(e, rt.twin_blast if last else rt.twin_cut, &"physical", null, TWINS, true)
	_cut = (_cut + 1) % 4
	return rt.twin_seconds / (1.0 + haste())


# ---------------------------------------------------------------- falling with the wings open (SR5)

func fall(speed: float, pull: float) -> float:
	if speed > 0.0 or not player.auras.has(&"moth_boots"):
		return speed - pull
	return maxf(speed - pull * rt.wings_gravity, -rt.wings_fastest)


# ---------------------------------------------------------------- every frame

func _class_process(delta: float) -> void:
	if _aiming and (not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or GameWindow.open_count > 0 or Settings.is_menu_open() or not player.can_act()):
		_aiming = false
	sight = move_toward(sight, 1.0 if _aiming and now() - _aim_since >= rt.tap_seconds else 0.0, delta / rt.zoom_seconds)
	_still = 0.0 if player.is_moving else _still + delta
	if enraged():
		row.quiet = 0.0
	elif two_guns() and row.fury >= rt.fury_max:
		_rage_on(rt.rage_seconds)
		Game.log_text("Enraged!")
		Fx.ring(player.get_parent(), player.global_position, BLUE, 3.0, 0.4)
		Fx.sound(player.get_parent(), "reiver_crown", player.global_position, -4.0)
	row.tick(delta)
	if crowned != null and (not is_instance_valid(crowned) or crowned.is_dead or not crowned.auras.has(&"crowned")):
		_drop_crown()
	if not tricks.is_empty() and not player.auras.has(&"trick_rounds"):
		tricks.clear()
	if kills > 0 and not player.in_combat() and not recently_attacked():
		kills = 0
		player.auras.remove(&"reiver_song")
	song.layers = _song_layers()


## Drums while you fight. Each instrument after that has to be earned (SR12).
func _song_layers() -> int:
	if player.auras.has(&"stephens_day"):
		return ReiverSong.ALL
	if player.is_dead or not (player.in_combat() or recently_attacked()):
		return 0
	var n := 1
	n += 1 if row.hits >= 3 or row.fury >= 35.0 else 0
	n += 1 if enraged() or is_instance_valid(crowned) else 0
	return mini(ReiverSong.ALL, n + (kills if has_passive(&"stuck_in_my_head") else 0))


func _on_dealt_damage(_hit: HitInfo, target: EnemyBase) -> void:
	if enraged() and _hit.is_small:
		heal_unit(player, player.max_health * rt.rage_heal, false, false)
	if not target.is_dead:
		return
	if target.is_boss:
		Game.announce(BOSS_LINE, BLUE)
	if has_passive(&"stuck_in_my_head"):
		kills += 1
		player.auras.apply(&"reiver_song", INF, rt.song_speed * mini(kills, ReiverSong.ALL))


func on_player_died() -> void:
	super()
	tricks.clear()
	_drop_crown()
	row.spend_all()
	row.miss()
	kills = 0
	_aiming = false
	Game.announce(DEATH_LINE, BLUE)


# ---------------------------------------------------------------- spells

func _check_use(a: AbilityData, _target: EnemyBase) -> String:
	match a.id:
		&"snapped_string", &"last_word":
			var hits := _sight_line(_reach(), rt.heart_width)
			if hits.is_empty():
				return "Nobody in your sights"
			var foe := _seen[hits[0].index]
			if a.id == &"last_word" and foe.health > foe.max_health * rt.last_word_below:
				return "Too healthy for a last word"
	return ""


func _reach() -> float:
	return rt.twin_heart_reach if two_guns() else rt.gun_reach


## The Crown, or an enemy that is nearly done, lights up the spell for it.
func slot_highlighted(a: AbilityData) -> bool:
	match a.id:
		&"heartseeker":
			return is_instance_valid(crowned) or row.fury >= rt.fury_max
		&"last_word":
			var t := player.targeting.resolve_enemy()
			return t != null and t.health <= t.max_health * rt.last_word_below
		&"trick_rounds":
			return not tricks.is_empty()
		&"shrug_it_off":
			return player.auras.has(&"shrug_it_off")
	return super(a)


func _execute_ability(a: AbilityData, target: EnemyBase) -> void:
	match a.id:
		&"heartseeker":
			_heartseeker(a)
		&"trick_rounds":
			tricks.assign(TRICKS.slice(0, rt.trick_shots))
			player.auras.apply(&"trick_rounds", a.buff_duration)
			Fx.sound(player.get_parent(), "cast_start", player.global_position, -6.0)
		&"snapped_string":
			_snapped_string(a)
		&"last_word":
			_last_word(a)
		&"first_through_the_door":
			_first_through(a, target)
		&"ringing_steel":
			_play(&"swing_a")
			Fx.ring(player.get_parent(), player.global_position, BLUE, a.radius, 0.35)
			Fx.sound(player.get_parent(), "axe", player.global_position, -3.0)
			for e in enemies_within(player.global_position, a.radius):
				deal_damage(e, a.damage, a.school, a)
		&"shrug_it_off":
			player.auras.apply(&"shrug_it_off", a.buff_duration)
			Fx.ring(player.get_parent(), player.global_position, BLUE, 1.6, 0.3)
		&"loud_distraction":
			_loud_distraction(a)
		&"you_and_me":
			if is_instance_valid(duel):
				duel.auras.remove(&"you_and_me")
			duel = target
			target.auras.apply(&"you_and_me", a.buff_duration)
			Fx.ring(player.get_parent(), target.global_position, Color(1.0, 0.4, 0.3), target.body_radius + 1.5, 0.6)
			Fx.sound(player.get_parent(), "slam", target.global_position, -6.0)
		&"stephens_day":
			_stephens_day(a)
		&"moth_boots":
			_moth_boots(a)


## SR6: all the Fury, through everyone on the line.
func _heartseeker(a: AbilityData) -> void:
	var hits := _sight_line(_reach(), rt.heart_width)
	var spent := row.fury
	# A miss only costs part of it.
	_set_resource(spent * rt.heart_miss_keeps if hits.is_empty() else 0.0)
	_play(&"thrust")
	var dir := -player.camera.global_basis.z
	_muzzle(_eye() + dir * _to_wall(_eye(), dir, _reach()), "reiver_heartseeker", 0.2, 0.45)
	player.external_velocity -= dir * Vector3(1, 0, 1) * rt.heart_kick
	shot.emit(not hits.is_empty(), not hits.is_empty() and hits[0].weak)
	var foes: Array[EnemyBase] = _seen.duplicate()
	for h in hits:
		var foe := foes[h.index]
		var crown := foe == crowned
		if crown:
			_drop_crown()
		Fx.spray(player.get_parent(), h.at, BLUE, 26, 9.0)
		deal_damage(foe, row.heartseeker(spent, h.depth, h.weak, crown), a.school, a)


func _snapped_string(a: AbilityData) -> void:
	var hits := _sight_line(_reach(), rt.heart_width)
	if hits.is_empty():
		return
	var foe := _seen[hits[0].index]
	_play(&"thrust")
	_muzzle(hits[0].at, "reiver_gun", 0.05, 0.2)
	if foe.is_casting() and interrupt_target(foe):
		row.add(rt.string_fury * fury_multiplier())
		Fx.spray(player.get_parent(), foe.center(), Color(1.0, 0.95, 0.7), 18, 7.0)
	deal_damage(foe, a.damage, a.school, a)


func _last_word(a: AbilityData) -> void:
	var hits := _sight_line(_reach(), rt.heart_width)
	if hits.is_empty():
		return
	var foe := _seen[hits[0].index]
	_play(&"thrust")
	_muzzle(hits[0].at, "reiver_heartseeker", 0.12, 0.35)
	deal_damage(foe, a.damage, a.school, a)
	if foe.is_dead:
		row.add(rt.last_word_fury)


func _first_through(a: AbilityData, target: EnemyBase) -> void:
	var to := target.global_position - player.global_position
	to.y = 0.0
	_play(&"thrust")
	player.dash(to, maxf(0.0, to.length() - target.body_radius - 1.4), a.dash_seconds)
	Fx.sound(player.get_parent(), "axe", player.global_position, -3.0)
	get_tree().create_timer(a.dash_seconds, false).timeout.connect(func() -> void:
		if player.is_dead or not is_instance_valid(target) or target.is_dead:
			return
		row.add(rt.charge_fury * fury_multiplier())
		Fx.ring(player.get_parent(), target.global_position, BLUE, 2.0, 0.3)
		if not target.is_boss:
			target.auras.apply(&"stunned", rt.charge_stun)
		deal_damage(target, a.damage, a.school, a))


func _loud_distraction(a: AbilityData) -> void:
	var at := cast_point
	Fx.hurl(player.get_parent(), &"stone", player.hand_position(), at, Color(0.9, 0.75, 0.4), 0.25)
	Fx.ring(player.get_parent(), at, Color(0.9, 0.75, 0.4), a.radius, 0.6)
	Fx.sound(player.get_parent(), "reiver_crown", at, 2.0)
	for e in enemies_within(at, a.radius):
		if not e.is_boss:
			e.pull_toward(at, a.buff_duration)


## SR8: the wren band marches round you, small enemies dance, and the whole song plays.
func _stephens_day(a: AbilityData) -> void:
	player.auras.apply(&"stephens_day", a.buff_duration, rt.day_haste)
	player.add_child(WrenBand.new().setup(a.buff_duration, rt.band_radius))
	Fx.ring(player.get_parent(), player.global_position, BLUE, a.radius, 0.8)
	Fx.sound(player.get_parent(), "reiver_crown", player.global_position)
	for e in enemies_within(player.global_position, a.radius):
		if not e.is_boss:
			e.auras.apply(&"stunned", rt.dance_seconds)
			WrenBand.dance(e, rt.dance_seconds)


## SR5: back, or the way you are moving, and up.
func _moth_boots(a: AbilityData) -> void:
	var keys := player.move_input()
	var way := Vector3(keys.x, 0.0, keys.y) if keys.length() > 0.1 else Vector3.BACK
	player.external_velocity = (player.global_basis * way).normalized() * rt.boots_back + Vector3.UP * rt.boots_up
	player.auras.apply(&"moth_boots", a.buff_duration)
	Fx.spray(player.get_parent(), player.global_position + Vector3(0, 0.3, 0), Color(0.8, 0.78, 0.68), 26, 4.0)
	Fx.sound(player.get_parent(), "swing_barrow_knight", player.global_position, -2.0)
	player.add_child(WrenBand.wings(a.buff_duration))


func reset_for_respawn() -> void:
	super()
	_cut = 0
