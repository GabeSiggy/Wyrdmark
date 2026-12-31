class_name Feel
extends Node
## Local hit sounds, directional reactions, boss hit stop, screen shake and cast sounds.
## It only listens to signals, so combat code doesn't need to know it exists.

var player: Player
var tuning: FeelTuning
var shake: float = 0.0
var _was_casting: bool = false


static func attach(p: Player) -> Feel:
	var f := Feel.new()
	f.name = "Feel"
	f.player = p
	p.add_child(f)
	return f


func _ready() -> void:
	tuning = Sfx.tuning()
	player.combat.dealt_damage.connect(_on_dealt_damage)
	player.combat.ability_used.connect(_on_ability_used)
	player.damaged.connect(_on_damaged)


func add_shake(amount: float) -> void:
	if tuning.shake_enabled:
		shake = minf(shake + amount, tuning.max_shake)


func _on_dealt_damage(hit: HitInfo, target: EnemyBase) -> void:
	if hit == null or target == null:
		return
	var big := hit.is_crit or not hit.is_small
	Sfx.play(target.get_parent(), Sfx.hit_id(hit.school), target.center(), tuning.hit_volume_db)
	if hit.is_crit:
		Sfx.play(target.get_parent(), "crit", target.center(), tuning.hit_volume_db - 4.0)
	if target.model != null and not target.is_boss and not target.model is BarrowPropModel and hit.amount>0 and not target.is_dead:
		target.model.lean_from_hit(target.global_position-player.global_position,big,tuning.hit_pop)
	elif target.model != null and target.is_boss:
		target.model.hit_react(tuning.big_hit_freeze_seconds if big else tuning.hit_freeze_seconds, tuning.hit_pop * (1.5 if big else 1.0))
	if big:
		add_shake(tuning.big_hit_shake + player.model.weapon.look.shake)
	player.model.weapon.hit(target.center(), big)


func _on_ability_used(_a: AbilityData) -> void:
	Sfx.play(player.get_parent(), player.model.weapon.look.swing_sound, player.hand_position(), tuning.swing_volume_db)


func _on_damaged(amount: float) -> void:
	if player.max_health <= 0.0 or amount <= 0.0:
		return
	var fraction := amount / player.max_health
	add_shake(tuning.hurt_shake(fraction))
	if fraction >= tuning.hurt_sound_min_fraction:
		Sfx.play(player.get_parent(), "player_hurt", player.center(), tuning.hurt_volume_db)


func _process(delta: float) -> void:
	var casting := player.combat != null and player.combat.casting != null
	if casting and not _was_casting:
		Sfx.play(player.get_parent(), "cast_start", player.hand_position(), tuning.cast_volume_db)
	_was_casting = casting
	var cam := player.camera
	if cam == null:
		return
	if player.first_person:
		shake = 0.0
	if shake > 0.001:
		cam.h_offset = randf_range(-shake, shake)
		cam.v_offset = randf_range(-shake, shake)
		shake = move_toward(shake, 0.0, tuning.shake_decay * delta * maxf(shake, 0.05))
	else:
		shake = 0.0
		cam.h_offset = 0.0
		cam.v_offset = 0.0
