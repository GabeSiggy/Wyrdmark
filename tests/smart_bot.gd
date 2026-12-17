extends RefCounted
## A better player than class_bot.gd, for the "earned" pull tests (dungeon spec DT17).
## On top of class_bot's rotation it: steps out of red telegraphs, interrupts any casting
## enemy near it (not just its target), kills dangerous enemies first, and uses defensives
## and the ultimate earlier. Use:  const SmartBot = preload("res://tests/smart_bot.gd")

const ClassBot = preload("res://tests/class_bot.gd")

const INTERRUPTS := {&"stormcaller": &"thunderclap", &"barrow_knight": &"hollow_bash", &"ogham_seer": &"stones_silence"}


static func step(p: Player, target: EnemyBase) -> void:
	if p.is_dead:
		return
	if _dodge(p):
		return
	_interrupt_any(p)
	_cooldowns(p, target)
	if _kite(p):
		return
	ClassBot.step(p, target, true)


## Kill order: frenzied first, then casters that silence or fear, then threat stackers, then lowest health.
static func pick_target(enemies: Array[EnemyBase], p: Player) -> EnemyBase:
	var best: EnemyBase = null
	var best_score := -INF
	for e in enemies:
		var score := -e.health / 1000.0 - p.global_position.distance_to(e.global_position) * 0.05
		if e is Enemy:
			var en := e as Enemy
			if en.is_frenzied():
				score += 100.0
			if en.data.silence_interval > 0.0 or en.data.special == &"keen":
				score += 60.0
			if en.data.on_hit_threat != &"":
				score += 20.0
		if score > best_score:
			best_score = score
			best = e
	return best


static func _telegraphs(p: Player) -> Array[Telegraph]:
	var list: Array[Telegraph] = []
	for n in p.get_parent().find_children("*", "Telegraph", true, false):
		var t := n as Telegraph
		if t != null and is_instance_valid(t) and not t.is_queued_for_deletion():
			list.append(t)
	return list


## Step out of any telegraph the player stands in (a sidestep, like a player would). Moving
## stops a cast, so this costs the bot its cast too.
static func _dodge(p: Player) -> bool:
	var tgs := _telegraphs(p)
	var inside := false
	for t in tgs:
		if t.contains(p.global_position):
			inside = true
			break
	if not inside:
		return false
	for dist: float in [3.0, 5.0, 7.0, 9.0]:
		for i in 8:
			var a := TAU * i / 8.0
			var spot: Vector3 = p.global_position + Vector3(cos(a), 0.0, sin(a)) * dist
			var safe := true
			for t in tgs:
				if t.contains(spot):
					safe = false
					break
			if safe:
				if p.combat != null and p.combat.casting != null:
					p.combat.interrupt_own_cast("dodged")
				p.global_position = spot
				return true
	return false


## Ranged classes back away from melee enemies now and then (a short step, every 3s at most).
static var _last_kite: float = -10.0


static func _kite(p: Player) -> bool:
	if p.combat.class_id == &"barrow_knight" or Game.time - _last_kite < 3.0:
		return false
	if p.combat.casting != null and p.combat.cast_remaining < 0.6:
		return false
	var push := Vector3.ZERO
	for n in p.get_tree().get_nodes_in_group(&"enemies"):
		var e := n as EnemyBase
		if e == null or e.is_dead or not e.in_combat or e.is_boss:
			continue
		var to := p.global_position - e.global_position
		to.y = 0.0
		if to.length() < 3.5:
			push += to.normalized() if to.length() > 0.01 else Vector3.BACK
	if push == Vector3.ZERO:
		return false
	var spot := p.global_position + push.normalized() * 6.0
	for t in _telegraphs(p):
		if t.contains(spot):
			return false
	_last_kite = Game.time
	if p.combat.casting != null:
		p.combat.interrupt_own_cast("kited")
	p.global_position = spot
	return true


## True while a patrol pack is idle within `radius` of `point` (wait for it to walk past).
static func patrol_near(tree: SceneTree, point: Vector3, radius: float) -> bool:
	for n in tree.get_nodes_in_group(&"packs"):
		var pk := n as Pack
		if pk == null or pk.patrol_points.size() < 2 or pk.is_cleared or pk.is_engaged():
			continue
		if pk.global_position.distance_to(point) < radius:
			return true
	return false


static func _interrupt_any(p: Player) -> void:
	var id: StringName = INTERRUPTS.get(p.combat.class_id, &"")
	if id == &"":
		return
	var c := p.combat
	var i := c.slot_of(id)
	if i < 0 or not c.cooldowns.is_ready(id, false):
		return
	for n in p.get_tree().get_nodes_in_group(&"enemies"):
		var e := n as EnemyBase
		if e == null or e.is_dead or not e.is_casting() or not e.cast_interruptible:
			continue
		if p.global_position.distance_to(e.global_position) > 25.0:
			continue
		var old := p.targeting.current_target
		p.targeting.set_target(e)
		var to := e.global_position - p.global_position
		p.camera_yaw = atan2(-to.x, -to.z)
		p.rotation.y = p.camera_yaw
		c.try_use(i)
		if old != null and is_instance_valid(old) and not old.is_dead:
			p.targeting.set_target(old)
		return


static func _enemies_in_combat(p: Player) -> int:
	var n := 0
	for e in p.get_tree().get_nodes_in_group(&"enemies"):
		var eb := e as EnemyBase
		if eb != null and not eb.is_dead and eb.in_combat:
			n += 1
	return n


static func _cooldowns(p: Player, target: EnemyBase) -> void:
	var c := p.combat
	var hp := p.health / p.max_health
	var many := _enemies_in_combat(p) >= 3
	match c.class_id:
		&"stormcaller":
			if hp < 0.95:
				ClassBot.use(c, &"tide_barrier")
			if hp < 0.55 or (many and hp < 0.8):
				ClassBot.use(c, &"rain_ward")
			if many or target.is_boss:
				ClassBot.use(c, &"maelstrom")
		&"barrow_knight":
			if hp < 0.55 or (many and hp < 0.75):
				ClassBot.use(c, &"bone_wall")
			var kc := c as BarrowKnightCombat
			if kc != null and kc.grit >= 40.0 and hp < 0.85:
				ClassBot.use(c, &"deaths_toll")
		&"ogham_seer":
			if hp < 0.85:
				ClassBot.use(c, &"rowan_ward")
			if hp < 0.5:
				ClassBot.use(c, &"barkskin_ward")
			if hp < 0.55 or (many and hp < 0.7):
				ClassBot.use(c, &"grove_circle")
