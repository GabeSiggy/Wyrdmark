class_name EnemyBase
extends CharacterBody3D
## Shared code for anything the player can target and hurt:
## training dummies, trash enemies and bosses.

signal died(enemy: EnemyBase)
signal damaged(enemy: EnemyBase, hit: HitInfo)

const LAYER_WORLD := 1
const LAYER_ENEMY := 2
const LAYER_PLAYER := 4

@export var display_name: String = "Enemy"
@export var max_health: float = 10000.0
@export var body_color: Color = Color(0.55, 0.4, 0.3)
@export var body_height: float = 2.0
@export var body_radius: float = 0.5
@export var is_boss: bool = false

var health: float = 10000.0
var auras := AuraSet.new()
var is_dead: bool = false
var in_combat: bool = false
## Water: seconds spent standing in water (Soaked after 2s, dungeon spec D5).
var water_seconds: float = 0.0
var permanently_soaked: bool = false

## Casting state, shown on the target frame.
var cast_name: String = ""
var cast_total: float = 0.0
var cast_remaining: float = 0.0
var cast_interruptible: bool = false
var _cast_callback: Callable

## Damage over time from players (Marrow Rend's bleed). id -> Dictionary, see apply_dot().
var dots: Dictionary = {}

## Who this enemy attacks (group roles spec G1 to G6). Solo it only ever holds the player.
var threat := ThreatTable.new()

var external_velocity: Vector3 = Vector3.ZERO
var _pull_point: Vector3
var _pull_remaining: float = 0.0
var spawn_position: Vector3

## Online co-op (spec N11): this enemy's id on every machine, and where the host last said it was.
var net_id: int = 0
var net_target_pos: Vector3
var net_target_yaw: float = 0.0

var _body_mesh: MeshInstance3D
## The posable model, when this enemy has one (models spec). null = the old capsule.
var model: CharacterModel = null
var _body_mat: StandardMaterial3D
var _target_ring: MeshInstance3D
var _hover_ring: MeshInstance3D
var _name_label: Label3D
var _gravity: float = 20.0


func _ready() -> void:
	add_to_group(&"enemies")
	collision_layer = LAYER_ENEMY
	collision_mask = LAYER_WORLD | LAYER_PLAYER
	health = max_health
	spawn_position = global_position
	var gt := GroupRolesTuning.load_default()
	if gt != null:
		threat.switch_margin = gt.switch_margin
	net_target_pos = global_position
	net_target_yaw = rotation.y
	Net.register_enemy(self)
	if is_puppet():
		auras = NetAuraSet.new(func(kind: StringName, args: Array) -> void: Net.send_enemy_call(self, &"aura_" + kind, args))
	_build_body()
	_build_rings()


## True on a friend's machine: this is a copy of the host's enemy. Its AI is off; the host's
## snapshots move it, and hits and effects on it are sent to the host (online co-op spec N11 to N13).
func is_puppet() -> bool:
	return Net.is_client()


func _build_body() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = body_radius
	capsule.height = maxf(body_height, body_radius * 2.0)
	shape.shape = capsule
	shape.position.y = body_height * 0.5
	add_child(shape)
	model = _make_model()
	if model != null:
		model.host = self
		add_child(model)
		_body_mat = model.body_material
		_build_name_label()
		return
	_body_mesh = MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = body_radius
	mesh.height = maxf(body_height, body_radius * 2.0)
	_body_mesh.mesh = mesh
	_body_mesh.position.y = body_height * 0.5
	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = body_color
	_body_mesh.material_override = _body_mat
	add_child(_body_mesh)
	# A small "face" so you can see which way it looks.
	var face := MeshInstance3D.new()
	var face_box := BoxMesh.new()
	face_box.size = Vector3(body_radius * 0.9, 0.18, 0.2)
	face.mesh = face_box
	var face_mat := StandardMaterial3D.new()
	face_mat.albedo_color = Color(1.0, 0.85, 0.4)
	face_mat.emission_enabled = true
	face_mat.emission = Color(1.0, 0.7, 0.2)
	face.material_override = face_mat
	face.position = Vector3(0, body_height * 0.82, -body_radius * 0.9)
	add_child(face)
	_build_name_label()


## Subclasses return a model to use instead of the capsule (bosses, see scripts/models/).
func _make_model() -> CharacterModel:
	return null


func _build_name_label() -> void:
	_name_label = Label3D.new()
	_name_label.text = display_name
	_name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_label.font_size = 36
	_name_label.outline_size = 8
	_name_label.pixel_size = 0.006
	_name_label.position.y = maxf(body_height, model.top if model != null else 0.0) + 0.45
	_name_label.modulate = Color(1.0, 0.95, 0.8)
	_name_label.visible = wants_name()
	add_child(_name_label)
	add_child(preload("res://scripts/ui/overhead_effects.gd").new(_name_label))
	add_child(EnemyHealthBar.new(self, _name_label.position.y))


## Elite is the authored heavy role, including the Bell Warden and Drowned Brute.
func is_heavy() -> bool:
	return not is_boss and self is Enemy and (self as Enemy).data != null and (self as Enemy).data.role == &"elite"


func wants_name() -> bool:
	return not is_boss and (is_heavy() or not self is Enemy or self is Townsfolk or self is BogEnemy)



func shows_health() -> bool:
	return not is_dead and _name_label.visible and (is_heavy() or self is TrainingDummy)


func _ring(color: Color, radius: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.08
	torus.outer_radius = radius
	mi.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mi.material_override = mat
	mi.position.y = 0.06
	mi.scale = Vector3(1, 0.2, 1)
	mi.visible = false
	add_child(mi)
	return mi


func _build_rings() -> void:
	_target_ring = _ring(Color(1.0, 0.25, 0.2), body_radius + 0.6)
	_hover_ring = _ring(Color(1.0, 0.9, 0.3), body_radius + 0.45)


func set_targeted(on: bool) -> void:
	if _target_ring:
		_target_ring.visible = on


func set_reticle_hover(on: bool) -> void:
	if _hover_ring:
		_hover_ring.visible = on


func center() -> Vector3:
	return global_position + Vector3(0, body_height * 0.6, 0)


func is_soaked() -> bool:
	return permanently_soaked or auras.has(&"soaked")


## Whether lightning may arc to this enemy (classes spec C8). Trash overrides this so an arc
## never wakes an enemy that isn't already fighting.
func can_take_arcs() -> bool:
	return true


## Whether the target key (Tab) stops at this one. Calm townsfolk are skipped (Salt Court, Oran).
func can_tab_to() -> bool:
	return true


func apply_soaked(seconds: float) -> void:
	if is_dead:
		return
	if is_puppet():
		(auras as NetAuraSet).apply_local(&"soaked", seconds)
		Net.send_enemy_call(self, &"apply_soaked", [seconds])
		return
	auras.apply(&"soaked", seconds)
	auras.douse(_tuning().fire_auras)


func _tuning() -> CombatTuning:
	return load("res://data/tuning/combat_tuning.tres") as CombatTuning


## Multiplier on damage this enemy takes. Bosses and shields override it.
func incoming_damage_multiplier(_hit: HitInfo) -> float:
	var m := 1.0
	if auras.has(&"warded"):
		m *= 0.25
	if auras.has(&"shelled"):
		m *= 0.2
	# Marrow Rend: takes more damage from everyone while it bleeds.
	if auras.has(&"rended"):
		m *= 1.0 + auras.value(&"rended")
	# Hawthorn Hex (group roles spec G18): takes more damage from everyone.
	if auras.has(&"hawthorn_hex"):
		m *= 1.0 + auras.value(&"hawthorn_hex")
	return m


func _damage_number(text: String, color: Color, big: bool) -> void:
	if is_heavy():
		for bars in get_tree().get_nodes_in_group(&"heavy_bars"):
			if bars.get_viewport() == get_viewport() and bars.is_visible_in_tree():
				bars.show_damage(self, text, color, big)
				return
	Fx.floating_text(get_parent(), center() + Vector3(0, 0.8, 0), text, color, big)


func take_hit(hit: HitInfo) -> void:
	if is_dead:
		return
	if is_puppet():
		# Send the hit as dealt; the host applies shields and debuffs to the real enemy.
		Net.send_hit(self, hit)
		hit.amount *= incoming_damage_multiplier(hit)
		health = maxf(health - hit.amount, 1.0)
		_damage_number(str(int(round(hit.amount))) + ("!" if hit.is_crit else ""), Fx.school_color(hit.school), hit.is_crit)
		damaged.emit(self, hit)
		return
	hit.amount *= incoming_damage_multiplier(hit)
	# Testing switch (F10 one-shot): the player's hits take all remaining health.
	if Game.debug_one_shot and hit.source is Player:
		hit.amount = maxf(hit.amount, health)
	health -= hit.amount
	var text := str(int(round(hit.amount)))
	if hit.is_crit:
		text += "!"
	var color := Fx.school_color(hit.school)
	# You only see your own damage numbers (spec N17), not a friend's.
	if not (hit.source is RemotePlayer):
		_damage_number(text, color, hit.is_crit)
	_add_damage_threat(hit)
	_apply_curse(hit)
	damaged.emit(self, hit)
	_on_damaged(hit)
	if health <= 0.0:
		health = 0.0
		_die()


# ---------------------------------------------------------------- threat (group roles spec)

## Damage makes threat for its source: damage times the source's class threat multiplier (G1).
func _add_damage_threat(hit: HitInfo) -> void:
	var src := hit.source
	if src == null or not is_instance_valid(src) or not src.is_in_group(&"party"):
		return
	var mult := 1.0
	if src.has_method(&"threat_multiplier"):
		mult = src.call(&"threat_multiplier")
	threat.add(src, hit.amount * mult)


## A member who slotted a curse passive puts it on enemies they hit, solo too (group roles spec G18).
func _apply_curse(hit: HitInfo) -> void:
	if is_dead or hit.source == null or not is_instance_valid(hit.source):
		return
	for d in GroupBuffs.curses_of(hit.source):
		var value := d.curse_damage_dealt_reduction + d.curse_damage_taken + d.curse_slow
		auras.apply(d.id, d.curse_seconds, value)


## Curse of the Grave: a cursed enemy deals less damage. Enemy.dmg() and BossBase.dmg() use it.
func outgoing_damage_multiplier() -> float:
	var m := 1.0 - auras.value(&"curse_of_the_grave") if auras.has(&"curse_of_the_grave") else 1.0
	# Weakened by a spender (Headsman's Due, Bonewhirl, Menhir Shot).
	return m * (1.0 - auras.value(&"weakened"))


## Squall Hex: a cursed enemy moves and casts slower.
func slow_multiplier() -> float:
	return 1.0 - auras.value(&"squall_hex") if auras.has(&"squall_hex") else 1.0


## True while this enemy is fighting (trash in combat, a boss engaged).
func is_fighting() -> bool:
	return in_combat and not is_dead


## A party member healed someone, on the machine that runs the world.
static func on_party_heal(tree: SceneTree, healer: Node, healed: float) -> void:
	add_heal_threat(tree, healer, healed)
	for n in tree.get_nodes_in_group(&"enemies"):
		var b := n as BossBase
		if b != null and b.is_engaged and not b.is_dead:
			b.on_party_healed(healed)


## Healing makes threat (G2): heal_threat_per_point per point healed, split evenly between
## every enemy in combat. Call it with the healing actually done.
static func add_heal_threat(tree: SceneTree, healer: Node, healed: float) -> void:
	if tree == null or healer == null or healed <= 0.0 or not healer.is_in_group(&"party"):
		return
	var gt := GroupRolesTuning.load_default()
	if gt == null or gt.heal_threat_per_point <= 0.0:
		return
	var fighting: Array[EnemyBase] = []
	for n in tree.get_nodes_in_group(&"enemies"):
		var e := n as EnemyBase
		if e != null and e.is_fighting():
			fighting.append(e)
	if fighting.is_empty():
		return
	var each := healed * gt.heal_threat_per_point / fighting.size()
	for e in fighting:
		e.threat.add(healer, each)


static func _is_valid_target(who: Object) -> bool:
	var n := who as Node
	return n != null and n.is_inside_tree() and n.is_in_group(&"party") and n.get(&"is_dead") != true and not is_hidden(n)


## Fog Bank (Stormcaller): a member inside sea fog can't be picked as a target (BT10).
static func is_hidden(n: Node) -> bool:
	var au: Variant = n.get(&"auras")
	return au is AuraSet and (au as AuraSet).has(&"fog_bank")


## Living party members (each Player and PartyBot).
func party_members() -> Array[Node3D]:
	var list: Array[Node3D] = []
	for n in get_tree().get_nodes_in_group(&"party"):
		var u := n as Node3D
		if u != null and u.get(&"is_dead") != true:
			list.append(u)
	return list


func nearest_party_member() -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for u in party_members():
		# Fog Bank: a hidden member is not chased, but area attacks still hit them.
		if is_hidden(u):
			continue
		var d := global_position.distance_squared_to(u.global_position)
		if d < best_d:
			best_d = d
			best = u
	return best


## Who to swing at and walk toward: the threat table's pick (G3 to G6). An enemy with an empty
## table (pulled by walking close, or a fight close by) takes the nearest party member (G4).
func attack_target() -> Node3D:
	var t := threat.pick(_is_valid_target) as Node3D
	if t == null and in_combat:
		var near := nearest_party_member()
		if near != null:
			var gt := GroupRolesTuning.load_default()
			threat.touch(near, gt.pull_threat if gt != null else 1.0)
			t = threat.pick(_is_valid_target) as Node3D
	return t


## Taunt (G6): the taunter goes above the top threat and is forced as the target for a while.
func taunt_by(who: Node, seconds: float) -> void:
	if is_puppet():
		Net.send_enemy_call(self, &"taunt_by", [seconds])
		return
	var gt := GroupRolesTuning.load_default()
	threat.taunt(who, seconds, gt.taunt_bonus if gt != null else 0.1)


## Play a pose on this enemy's model here and on every friend's screen.
func pose_tell(id: StringName, info: Dictionary = {}) -> void:
	if model != null:
		model.play_tell(id, info)
		Net.send_tell(self, id, info)


## Hook for subclasses (aggro, Devour tracking, glyph breaking).
func _on_damaged(_hit: HitInfo) -> void:
	pass


func heal(amount: float) -> void:
	if is_dead:
		return
	health = minf(health + amount, max_health)
	Fx.floating_text(get_parent(), center() + Vector3(0, 0.8, 0), "+" + str(int(amount)), Color(0.4, 1.0, 0.4))


func _die() -> void:
	is_dead = true
	cancel_cast()
	auras.clear()
	dots.clear()
	collision_layer = 0
	set_targeted(false)
	set_reticle_hover(false)
	_name_label.visible = false
	died.emit(self)
	var tw := create_tween()
	var fall_seconds := model.fall_down() if model != null else 0.0
	if fall_seconds > 0.0:
		tw.tween_interval(fall_seconds)
	else:
		tw.tween_property(self, "scale", Vector3(1.0, 0.1, 1.0), 0.5)
	tw.tween_callback(_after_death)


## Admin panel: dead at once, whatever shields it has (AP4).
func kill() -> void:
	if is_dead or is_puppet():
		return
	health = 0.0
	_die()


## Back on its feet at full health, at home and calm.
func rise_again() -> void:
	Net.send_rise(self)
	is_dead = false
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	collision_layer = LAYER_ENEMY
	scale = Vector3.ONE
	_name_label.visible = wants_name()
	if model != null:
		model.get_up()
	reset_enemy()


## Trash and bosses stay as corpses until reset; dummies override this.
func _after_death() -> void:
	if not is_dead:
		return
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED


# ---------------------------------------------------------------- casting

func start_cast(p_name: String, seconds: float, interruptible: bool, done: Callable) -> void:
	cast_name = p_name
	cast_total = seconds
	cast_remaining = seconds
	cast_interruptible = interruptible
	_cast_callback = done


func is_casting() -> bool:
	return cast_remaining > 0.0


func cancel_cast() -> void:
	cast_remaining = 0.0
	cast_name = ""
	_cast_callback = Callable()


## Returns true if a cast was stopped.
func interrupt() -> bool:
	if not is_casting() or not cast_interruptible:
		return false
	if is_puppet():
		Net.send_enemy_call(self, &"interrupt", [])
		Fx.floating_text(get_parent(), center() + Vector3(0, 1.2, 0), "Interrupted", Color(0.6, 0.9, 1.0), true)
		cancel_cast()
		return true
	Fx.floating_text(get_parent(), center() + Vector3(0, 1.2, 0), "Interrupted", Color(0.6, 0.9, 1.0), true)
	Game.log_text("Interrupted %s's %s." % [display_name, cast_name])
	cancel_cast()
	auras.apply(&"locked_out", 3.0)
	return true


func _tick_cast(delta: float) -> void:
	if cast_remaining <= 0.0:
		return
	cast_remaining -= delta
	if cast_remaining <= 0.0:
		cast_remaining = 0.0
		var cb := _cast_callback
		cast_name = ""
		_cast_callback = Callable()
		if cb.is_valid():
			cb.call()


# ---------------------------------------------------------------- movement

## Pull toward a point over a few seconds (Whirlpool, Undertow).
func pull_toward(point: Vector3, seconds: float) -> void:
	if is_puppet():
		Net.send_enemy_call(self, &"pull_toward", [point, seconds])
		return
	_pull_point = point
	_pull_remaining = seconds


func knockback(from: Vector3, strength: float) -> void:
	if is_puppet():
		Net.send_enemy_call(self, &"knockback", [from, strength])
		return
	var dir := global_position - from
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = Vector3.FORWARD
	external_velocity = dir.normalized() * strength + Vector3(0, 3.0, 0)


func face_toward(point: Vector3) -> void:
	var flat := Vector3(point.x - global_position.x, 0.0, point.z - global_position.z)
	if flat.length() < 0.05:
		return
	global_basis = Basis.looking_at(flat.normalized(), Vector3.UP)


func forward() -> Vector3:
	return -global_basis.z


## How far above someone's middle their head is.
const HEAD_UP := 0.7


## True when no wall, floor, stone or tree hides them (D59): it looks from its eyes at their middle
## and their head, so a low crate hides nobody.
func sees(who: Node3D) -> bool:
	var eyes := global_position + Vector3(0, body_height * 0.9, 0)
	var middle: Vector3 = who.call(&"center")
	var space := get_world_3d().direct_space_state
	for at: Vector3 in [middle + Vector3(0, HEAD_UP, 0), middle]:
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, at, LAYER_WORLD)).is_empty():
			return true
	return false


@onready var _unstick := Unstick.new(_tuning().unstick_patience)


## Physics steps between two checks of an idle enemy's footing (half a second).
const REST_TICKS := 30
var _rest_ticks: int = randi() % REST_TICKS
var _stood_at := Vector3.INF
var _rested: float = 0.0
@onready var _walk_path := WalkPath.new(_tuning().repath_seconds, _tuning().repath_metres)


## Where to walk now to reach `goal`: past the next corner if the level has a walk map (D57), else
## straight at it. Call once per physics frame.
func way_to(goal: Vector3) -> Vector3:
	var map := WalkMap.of(self)
	if map == null:
		return goal
	if _walk_path.is_stale(goal, get_physics_process_delta_time()):
		_walk_path.set_way(map.path(global_position, goal), goal)
	return _walk_path.aim(global_position, goal)


## An enemy that falls out of the level goes back to where it started.
func _rescue_below() -> float:
	var map := WalkMap.of(self)
	return -20.0 if map == null else minf(-20.0, map.lowest - 10.0)


## How far to go to someone. On another floor, being right above or below them isn't being there.
func _gap_to(goal: Vector3) -> float:
	var flat := Vector2(goal.x - global_position.x, goal.z - global_position.z).length()
	return global_position.distance_to(goal) if WalkMap.of(self) != null else flat


## Subclasses set this each frame to walk.
func desired_velocity() -> Vector3:
	return Vector3.ZERO


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if is_puppet():
		# Glide toward where the host says this enemy is; snap after a teleport.
		# The velocity is only for the model's walk animation.
		velocity = (net_target_pos - global_position) * 12.0
		if global_position.distance_to(net_target_pos) > 8.0:
			global_position = net_target_pos
		else:
			global_position = global_position.lerp(net_target_pos, minf(1.0, 12.0 * delta))
		rotation.y = lerp_angle(rotation.y, net_target_yaw, minf(1.0, 12.0 * delta))
		return
	var v := desired_velocity() * slow_multiplier()
	if _pull_remaining > 0.0:
		_pull_remaining -= delta
		var to := _pull_point - global_position
		to.y = 0.0
		v = to.normalized() * minf(to.length() * 3.0, 8.0) if to.length() > 0.8 else Vector3.ZERO
	elif auras.has(&"rooted"):
		v = Vector3.ZERO
	elif auras.has(&"slowed"):
		v *= 1.0 - clampf(auras.value(&"slowed"), 0.0, 0.9)
	if _unstick.is_pinned(global_position, v, delta):
		global_position.y += _tuning().unstick_lift
	if _is_resting(v):
		_rested += delta
		return
	velocity.x = v.x + external_velocity.x
	velocity.z = v.z + external_velocity.z
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = maxf(velocity.y, 0.0)
	if external_velocity.y > 0.0:
		velocity.y = external_velocity.y
		external_velocity.y = 0.0
	external_velocity.x = move_toward(external_velocity.x, 0.0, 20.0 * delta)
	external_velocity.z = move_toward(external_velocity.z, 0.0, 20.0 * delta)
	move_and_slide()
	if WaterZone.any_contains(get_tree(), global_position):
		water_seconds += delta + _rested
		if water_seconds >= _tuning().water_seconds_to_soak:
			apply_soaked(_tuning().soaked_duration)
	else:
		water_seconds = 0.0
	if global_position.y < _rescue_below():
		global_position = spawn_position
	_stood_at = global_position
	_rested = 0.0


## An idle enemy that stands where it stood has nothing to move, so 260 of them cost almost nothing.
## Now and then it checks its footing anyway, in case the floor has gone.
func _is_resting(v: Vector3) -> bool:
	_rest_ticks += 1
	if in_combat or not is_on_floor() or v != Vector3.ZERO or external_velocity != Vector3.ZERO or global_position != _stood_at or _rest_ticks >= REST_TICKS:
		_rest_ticks = 0
		return false
	return true


func _process(delta: float) -> void:
	if is_dead:
		return
	auras.tick(delta)
	threat.tick(delta)
	_tick_dots(delta)
	_tick_cast(delta)
	_update_tint()


func _update_tint() -> void:
	if _body_mat == null:
		return
	var c := body_color
	if is_soaked():
		c = c.lerp(Color(0.25, 0.55, 1.0), 0.35)
	if auras.has(&"warded"):
		c = c.lerp(Color(0.9, 0.8, 1.0), 0.4)
	if auras.has(&"shelled"):
		c = c.lerp(Color(0.6, 0.6, 0.6), 0.6)
	_body_mat.albedo_color = c
	_body_mat.emission_enabled = is_soaked()
	_body_mat.emission = Color(0.05, 0.15, 0.4)


# ---------------------------------------------------------------- damage over time

## Starts (or refreshes) a damage-over-time effect. Each tick goes through the player's
## combat.deal_damage, so gear, Lone Path and crits apply, and the meter counts it.
func apply_dot(id: StringName, combat: ClassCombat, ability: AbilityData, tick_damage: float, tick_seconds: float, seconds: float, school: StringName) -> void:
	if is_dead:
		return
	dots[id] = {"combat": combat, "ability": ability, "damage": tick_damage, "every": tick_seconds,
		"timer": tick_seconds, "left": seconds, "school": school}


func has_dot(id: StringName) -> bool:
	return dots.has(id)


## Damage the effect would still deal if left to run.
func dot_remaining_damage(id: StringName) -> float:
	if not dots.has(id):
		return 0.0
	var d: Dictionary = dots[id]
	return d["damage"] * floorf(d["left"] / d["every"])


func remove_dot(id: StringName) -> void:
	dots.erase(id)


func _tick_dots(delta: float) -> void:
	for id: StringName in dots.keys():
		if not dots.has(id):
			continue
		var d: Dictionary = dots[id]
		d["left"] -= delta
		d["timer"] -= delta
		if d["timer"] <= 0.0:
			d["timer"] += d["every"]
			var c: ClassCombat = d["combat"]
			if c != null and is_instance_valid(c):
				c.deal_damage(self, d["damage"], d["school"], d["ability"], (d["ability"] as AbilityData).display_name if d["ability"] != null else String(id))
			if is_dead:
				return
		if d["left"] <= 0.0:
			dots.erase(id)


## Called when the player wipes: heal up and go home.
func reset_enemy() -> void:
	if is_dead:
		return
	health = max_health
	auras.clear()
	dots.clear()
	threat.clear()
	cancel_cast()
	in_combat = false
	external_velocity = Vector3.ZERO
	_pull_remaining = 0.0
	global_position = spawn_position
