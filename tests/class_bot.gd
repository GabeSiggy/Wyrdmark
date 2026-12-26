extends RefCounted
## A simple rotation for each class, used by the autotests (dungeon, balance, mana, classes).
## It plays like a careful beginner: no dodging, but it uses the core rotation, defensives and
## interrupts. It cheats a little on movement: it teleports to its preferred range.
## Use:  const ClassBot = preload("res://tests/class_bot.gd")  then  ClassBot.step(player, target)


## How far from the target each class likes to stand.
static func preferred_range(p: Player) -> float:
	if _melee_spender(p.combat):
		return 3.0
	match p.combat.class_id:
		&"barrow_knight":
			return 3.0
		&"ogham_seer":
			return 8.0
	return 10.0


## The spender the bot uses: the everyday one, when there are more.
static func spender(c: ClassCombat) -> AbilityData:
	var i := c.main_spender_slot()
	return c.abilities[i] if i >= 0 else null


static func _melee_spender(c: ClassCombat) -> bool:
	var a := spender(c)
	return a != null and (a.range_style == "melee" or a.id == &"storm_mantle" or a.id == &"walking_grove")


static func spend(c: ClassCombat) -> bool:
	return c.slate.runes.size() >= RuneSlate.SIZE and spender(c) != null and use(c, spender(c).id)


## `--spender=hammerfall` puts that spender on key 6 and leaves it as the only one.
static func apply_spender_flag(c: ClassCombat) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--spender="):
			var l := c.loadout.copy()
			l.slots[4] = ""
			l.slots[5] = arg.trim_prefix("--spender=")
			assert(l.is_valid(c.pool_kinds()), "no such spender")
			c.apply_loadout(l)


static func use(c: ClassCombat, id: StringName) -> bool:
	var i := c.slot_of(id)
	return i >= 0 and c.try_use(i)


## One decision. Call it every 0.1s.
static func step(p: Player, target: EnemyBase, survive: bool = false) -> void:
	var c := p.combat
	p.targeting.set_target(target)
	var to := target.global_position - p.global_position
	to.y = 0.0
	# Close in for melee, or keep the Seer near enough for Pebbles.
	var want := preferred_range(p)
	if (c.class_id != &"stormcaller" or _melee_spender(c)) and to.length() > want + 2.0:
		p.global_position = target.global_position - to.normalized() * want + Vector3(0, 0.5, 0)
		to = target.global_position - p.global_position
		to.y = 0.0
	p.camera_yaw = atan2(-to.x, -to.z)
	p.rotation.y = p.camera_yaw
	if c.casting != null:
		return
	match c.class_id:
		&"barrow_knight":
			_knight(p, c as BarrowKnightCombat, target, survive)
		&"ogham_seer":
			_seer(p, c as OghamSeerCombat, target, survive)
		_:
			_stormcaller(p, c as StormcallerCombat, target, to.length(), survive)


static func _stormcaller(p: Player, c: StormcallerCombat, target: EnemyBase, dist: float, survive: bool) -> void:
	if survive:
		if p.health < p.max_health * 0.7:
			use(c, &"tide_barrier")
		if p.health < p.max_health * 0.4:
			use(c, &"rain_ward")
		if target.is_casting() and target.cast_interruptible:
			use(c, &"thunderclap")
	if spend(c):
		return
	if dist < 14.0 and use(c, &"tidal_surge"):
		return
	if not target.is_soaked() and use(c, &"drench"):
		return
	if use(c, &"lightning_bolt"):
		return
	use(c, &"static_arc")


static func _knight(p: Player, c: BarrowKnightCombat, target: EnemyBase, survive: bool) -> void:
	if target.is_casting() and target.cast_interruptible:
		use(c, &"hollow_bash")
	if survive and p.health < p.max_health * 0.4:
		use(c, &"bone_wall")
	if c.grit >= 40.0 and (p.health < p.max_health * 0.75 or c.grit >= 90.0) and use(c, &"deaths_toll"):
		return
	if c.enemies_within(target.global_position, 6.0).size() >= 2 or target.is_boss:
		p.targeting.ground_override = target.global_position
		var placed := use(c, &"rot_field")
		p.targeting.ground_override = null
		if placed:
			return
	if spend(c):
		return
	if not target.has_dot(&"marrow_rend") and use(c, &"marrow_rend"):
		return
	if use(c, &"leeching_strike"):
		return
	if use(c, &"barrow_cleave"):
		return
	use(c, &"marrow_rend")


static func _seer(p: Player, c: OghamSeerCombat, target: EnemyBase, survive: bool) -> void:
	if target.is_casting() and target.cast_interruptible:
		use(c, &"stones_silence")
	if survive:
		if p.health < p.max_health * 0.35:
			use(c, &"barkskin_ward")
		if p.health < p.max_health * 0.4 and use(c, &"grove_circle"):
			return
		if p.health < p.max_health * 0.7 and use(c, &"rowan_ward"):
			return
	if c.pebbles >= 6 and c.dust < 3:
		use(c, &"grind")
	if c.slate.runes.size() >= 3:
		# Hawthorn-heavy stones go on the enemy; with you inside 8m they heal you too.
		p.targeting.ground_override = p.global_position.lerp(target.global_position, 0.6)
		var placed := spend(c)
		p.targeting.ground_override = null
		if placed:
			return
	if (c.dust >= 3 or c.enemies_in_cone(15.0, 90.0).size() >= 2) and use(c, &"dust_scatter"):
		return
	if use(c, &"pebble_shot"):
		return
	use(c, &"dust_scatter")
