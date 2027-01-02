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
	if player.combat is StormcallerCombat:
		player.combat.slam_landed.connect(thunderwake)


func add_shake(amount: float) -> void:
	if tuning.shake_enabled:
		shake = minf(shake + amount, tuning.max_shake)


func _on_dealt_damage(hit: HitInfo, target: EnemyBase) -> void:
	if hit == null or target == null:
		return
	var caster := player.combat as StormcallerCombat
	if caster and caster.kit and caster.kit.weapon_id == "hammer" and hit.ability_name == caster.kit.weapon.title:
		# Per-body recoil only. The attack emits one impact for the whole cone.
		if target.model and not target.is_boss and not target.is_dead and not target.model is BarrowPropModel:
			target.model.lean_from_hit(target.global_position-player.global_position, true, tuning.hit_pop * tuning.slam_reaction)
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
		if slam_time < tuning.slam_seconds and tuning.shake_enabled:
			var phase := slam_time / tuning.slam_seconds
			cam.v_offset = -minf(tuning.slam_shake, tuning.max_shake) * cos(phase * TAU * 1.5) * (1.0-phase)
			cam.h_offset = 0.0
			slam_time += delta
			return
	if shake > 0.001:
		cam.h_offset = randf_range(-shake, shake)
		cam.v_offset = randf_range(-shake, shake)
		shake = move_toward(shake, 0.0, tuning.shake_decay * delta * maxf(shake, 0.05))
	else:
		shake = 0.0
		cam.h_offset = 0.0
		cam.v_offset = 0.0

var slam_time := 1.0
static var slam_sound: AudioStreamWAV


func thunderwake() -> void:
	slam_time = 0.0
	if not tuning.sound_enabled or DisplayServer.get_name() == "headless":
		return
	if not slam_sound:
		slam_sound = _forge_impact()
	var voice := AudioStreamPlayer.new()
	voice.stream = slam_sound
	voice.volume_db = tuning.slam_volume_db
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()


# Falling low drum, short crack and decaying metal partials. Independent of gameplay RNG.
static func _forge_impact() -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 24000
	var pcm := PackedByteArray()
	pcm.resize(sound.mix_rate * 2)
	var noise := RandomNumberGenerator.new()
	noise.seed = 135
	var rumble := 0.0
	for i in sound.mix_rate:
		var t := float(i) / sound.mix_rate
		var grit := noise.randf_range(-1, 1)
		rumble = lerpf(rumble, grit, 0.075)
		var drum := sin(TAU * (48*t + 4.0*(1.0-exp(-32*t)))) * exp(-6*t)
		var metal := (sin(TAU*386*t) + 0.55*sin(TAU*937*t)) * exp(-8*t)
		var sample := drum*0.68 + metal*0.18 + grit*exp(-45*t)*0.68 + rumble*exp(-4*t)
		pcm.encode_s16(i*2, int(30000 * tanh(sample) * minf(t*1500,1)))
	sound.data = pcm
	return sound
