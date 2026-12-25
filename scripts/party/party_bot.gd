class_name PartyBot
extends Node3D
## A stand-in party member (group roles spec, "Party bots"): a Shieldbearer tank, a Mender healer
## or a Striker DPS, driven by a PartyBotData file. It joins the "party" group, so enemies put it
## on their threat tables, it gets and gives party buffs, and the Ogham Seer can heal and revive it
## ("allies" group). Simple on purpose: steady numbers, no rotation, no dodging.

signal died_bot(bot: PartyBot)

var data: PartyBotData
var display_name: String = "Party Bot"
var max_health: float = 10000.0
var health: float = 10000.0
var is_dead: bool = false
var auras := AuraSet.new()
var body_radius: float = 0.45
## The enemy it is fighting right now (the tank's pick, or the nearest enemy in combat).
var enemy: EnemyBase = null
## Totals for the autotest.
var damage_done: float = 0.0
var healing_done: float = 0.0
var damage_taken: float = 0.0

var _attack_timer: float = 1.0
var _heal_timer: float = 1.0
var _taunt_timer: float = 0.0
var _party_check: float = 0.0
var _mults: Dictionary = {}
var _label: Label3D
var _mat: StandardMaterial3D
var _base_max_health: float = 10000.0


static func from_data(d: PartyBotData) -> PartyBot:
	var b := PartyBot.new()
	b.data = d
	b.display_name = d.display_name
	b._base_max_health = d.max_health
	b.max_health = d.max_health
	b.health = d.max_health
	return b


func _ready() -> void:
	add_to_group(&"party")
	add_to_group(&"allies")
	add_to_group(&"party_bots")
	var body := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = body_radius
	mesh.height = 1.8
	body.mesh = mesh
	body.position.y = 0.9
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = data.body_color
	body.material_override = _mat
	add_child(body)
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 34
	_label.outline_size = 8
	_label.pixel_size = 0.006
	_label.position.y = 2.4
	_label.modulate = Color(0.75, 0.9, 1.0)
	add_child(_label)


# ---------------------------------------------------------------- party member interface

func party_class_id() -> StringName:
	return data.class_id


func role() -> StringName:
	return data.role


func threat_multiplier() -> float:
	return data.threat_multiplier


## Bots bring the passives listed in their data file (G16).
func party_buff_ids() -> Array[StringName]:
	return data.party_buffs


func center() -> Vector3:
	return global_position + Vector3(0, 1.0, 0)


func is_soaked() -> bool:
	return auras.has(&"soaked")


func apply_soaked(seconds: float) -> void:
	auras.apply(&"soaked", seconds)


func take_damage(amount: float, school: StringName = &"physical", _source_name: String = "", show_text: bool = true) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	if Game.debug_god_mode:
		amount = 0.0
	amount *= 1.0 - data.damage_reduction
	if auras.has(&"rowan_ward"):
		var shield := auras.value(&"rowan_ward")
		var absorbed := minf(shield, amount)
		amount -= absorbed
		if shield - absorbed <= 0.0:
			auras.remove(&"rowan_ward")
		else:
			auras.set_value(&"rowan_ward", shield - absorbed)
	health -= amount
	damage_taken += amount
	if show_text and amount >= 1.0:
		Fx.floating_text(get_parent(), center() + Vector3(0, 1.2, 0), "-" + str(int(amount)), Color(1.0, 0.4, 0.35))
	if health <= 0.0:
		_die()
	return amount


## Heals and returns how much health was restored.
func receive_heal(amount: float, show_text: bool = true) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var before := health
	health = minf(max_health, health + amount)
	if show_text and amount >= 1.0:
		Fx.floating_text(get_parent(), center() + Vector3(0, 1.2, 0), "+" + str(int(amount)), Color(0.4, 1.0, 0.4))
	return health - before


## Return from the Mound.
func revive(fraction: float) -> void:
	is_dead = false
	health = max_health * fraction
	rotation.z = 0.0


## The Group Drill resets: back on its feet at full health.
func reset_bot() -> void:
	is_dead = false
	health = max_health
	rotation.z = 0.0
	auras.clear()
	enemy = null


func stun(seconds: float, _label_text: String = "Stunned") -> void:
	auras.apply(&"stunned", seconds)


func root(seconds: float) -> void:
	auras.apply(&"rooted", seconds)


## Crowd control from trash (dungeon spec D31). Bots have no immunity window; a silence only stops
## a healer or striker, so it counts as a short stun for them.
func trash_cc(kind: StringName, seconds: float, label: String) -> bool:
	if is_dead:
		return false
	match kind:
		&"root":
			root(seconds)
		_:
			stun(seconds, label)
	return true


func _die() -> void:
	health = 0.0
	is_dead = true
	enemy = null
	rotation.z = deg_to_rad(80)
	Game.log_text("%s has fallen." % display_name)
	died_bot.emit(self)


# ---------------------------------------------------------------- behaviour

func _process(delta: float) -> void:
	_party_check -= delta
	if _party_check <= 0.0:
		_party_check = 0.5
		_refresh_party_buffs()
	_label.text = "%s (%s)\n%s" % [display_name, String(data.role).capitalize(), "DEAD" if is_dead else "%d / %d" % [int(health), int(max_health)]]
	_mat.albedo_color = Color(0.25, 0.25, 0.25) if is_dead else data.body_color
	if is_dead:
		return
	auras.tick(delta)
	var regen := float(_mults.get("regen_per_second", 0.0))
	if regen > 0.0 and enemy != null:
		health = minf(max_health, health + max_health * regen * delta)
	if auras.has(&"stunned"):
		return
	_taunt_timer -= delta
	enemy = _pick_enemy()
	match data.role:
		&"tank":
			_tank_step(delta)
		&"healer":
			_healer_step(delta)
		_:
			_dps_step(delta)


func _refresh_party_buffs() -> void:
	var gt := GroupRolesTuning.load_default()
	var buffs := GroupBuffs.active(GroupBuffs.party_choices(get_tree()), gt)
	_mults = GroupBuffs.multipliers(buffs)


static func fighting_enemies(tree: SceneTree) -> Array[EnemyBase]:
	var list: Array[EnemyBase] = []
	for n in tree.get_nodes_in_group(&"enemies"):
		var e := n as EnemyBase
		if e != null and e.is_fighting() and not (e is TrainingDummy):
			list.append(e)
	return list


## The party's tank, if there is one: a player of a tank class or a tank bot.
func _tank() -> Node3D:
	for n in get_tree().get_nodes_in_group(&"party"):
		if n is PartyBot and (n as PartyBot).data.role == &"tank" and not (n as PartyBot).is_dead:
			return n
		if n is Player and ClassData.of((n as Player).party_class_id()).role_id() == &"tank" and not (n as Player).is_dead:
			return n
	return null


func _tank_enemy(tank: Node3D) -> EnemyBase:
	if tank is PartyBot:
		return (tank as PartyBot).enemy
	if tank is Player:
		var t := (tank as Player).targeting.current_target
		if t != null and not t.is_dead and t.is_fighting():
			return t
	return null


func _nearest(list: Array[EnemyBase]) -> EnemyBase:
	var best: EnemyBase = null
	var best_d := INF
	for e in list:
		var d := global_position.distance_squared_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


func _pick_enemy() -> EnemyBase:
	var fighting := fighting_enemies(get_tree())
	if fighting.is_empty():
		return null
	if data.role == &"tank":
		# Go for an enemy that is hitting someone else first: that's the tank's job.
		var loose: Array[EnemyBase] = []
		for e in fighting:
			if e.threat.current != self:
				loose.append(e)
		if not loose.is_empty() and (enemy == null or enemy.is_dead or enemy.threat.current == self):
			return _nearest(loose)
		if enemy != null and not enemy.is_dead and enemy.is_fighting():
			return enemy
		return _nearest(fighting)
	var tank := _tank()
	if tank != null and tank != self:
		var te := _tank_enemy(tank)
		if te != null:
			return te
	if enemy != null and not enemy.is_dead and enemy.is_fighting():
		return enemy
	return _nearest(fighting)


func _move_toward(point: Vector3, want: float, delta: float) -> void:
	if auras.has(&"rooted"):
		return
	var to := point - global_position
	to.y = 0.0
	var d := to.length()
	if d > want + 0.5:
		global_position += to.normalized() * minf(data.move_speed * delta, d - want)
	if d > 0.1:
		look_at(Vector3(point.x, global_position.y, point.z), Vector3.UP)


func _tank_step(delta: float) -> void:
	if enemy == null:
		return
	_move_toward(enemy.global_position, data.preferred_range, delta)
	if data.taunt_cooldown > 0.0 and _taunt_timer <= 0.0 and enemy.threat.current != self \
			and global_position.distance_to(enemy.global_position) <= 30.0:
		_taunt_timer = data.taunt_cooldown
		enemy.auras.apply(&"taunted", data.taunt_seconds)
		enemy.taunt_by(self, data.taunt_seconds)
		Fx.streak(get_parent(), center(), enemy.center(), Fx.GRAVE_COLOR, 0.06, 0.4)
		Fx.floating_text(get_parent(), enemy.center() + Vector3(0, 1.4, 0), "Taunted", Fx.GRAVE_COLOR)
	_attack(delta)


func _dps_step(delta: float) -> void:
	if enemy == null:
		return
	_move_toward(enemy.global_position, data.preferred_range, delta)
	_attack(delta)


func _attack(delta: float) -> void:
	_attack_timer -= delta
	if _attack_timer > 0.0 or data.damage_per_second <= 0.0:
		return
	_attack_timer = data.attack_seconds
	if global_position.distance_to(enemy.global_position) > data.preferred_range + 3.0:
		return
	var amount := data.damage_per_second * data.attack_seconds
	if data.class_id == &"barrow_knight":
		amount *= float(_mults.get("physical_damage", 1.0))
	var school := &"physical" if data.class_id == &"barrow_knight" else &"lightning"
	var hit := HitInfo.make(amount, school, data.id, display_name, self)
	if data.preferred_range > 5.0:
		Fx.streak(get_parent(), center(), enemy.center(), data.body_color.lightened(0.5), 0.05, 0.15)
	enemy.take_hit(hit)
	damage_done += hit.amount


func _healer_step(delta: float) -> void:
	var tank := _tank()
	var anchor: Node3D = tank if tank != null and tank != self else (enemy as Node3D)
	if anchor != null:
		_move_toward(anchor.global_position, data.preferred_range, delta)
	_heal_timer -= delta
	if _heal_timer > 0.0:
		return
	var who := _lowest_party_member()
	if who == null:
		return
	_heal_timer = data.heal_seconds
	var done: float = who.call(&"receive_heal", data.heal_amount)
	healing_done += done
	if done > 0.0:
		Fx.streak(get_parent(), center(), who.call(&"center"), Color(0.5, 1.0, 0.5), 0.05, 0.25)
		EnemyBase.add_heal_threat(get_tree(), self, done)


## The living party member missing the most health (as a share), if anyone is hurt.
func _lowest_party_member() -> Node3D:
	var best: Node3D = null
	var best_frac := 0.999
	for n in get_tree().get_nodes_in_group(&"party"):
		var u := n as Node3D
		if u == null or u.get(&"is_dead") == true:
			continue
		var frac: float = (u.get(&"health") as float) / maxf(u.get(&"max_health") as float, 1.0)
		if frac < best_frac:
			best_frac = frac
			best = u
	return best
