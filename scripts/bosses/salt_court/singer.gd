class_name Singer
extends EnemyBase
## One of the Nine (salt-court NB30 to NB35). She moves, strikes and carries her own health. What her
## song does to the party is worked out by TheNine, who also says when she sings.

const SONGS := {&"low": "Lullaby", &"middle": "Serenade", &"high": "Shriek"}
const NAMES := {&"low": "Low Singer", &"middle": "Middle Singer", &"high": "High Singer"}
const SIZES := {&"low": Vector2(2.4, 1.0), &"middle": Vector2(2.4, 0.55), &"high": Vector2(4.1, 0.55)}
const COLORS := {&"low": Color(0.2, 0.26, 0.42), &"middle": Color(0.5, 0.42, 0.3), &"high": Color(0.55, 0.6, 0.66)}

var voice: StringName = &"low"
var choir: TheNine
var _strike_in: float = 2.0
## High voice: which way round the hall she drifts, and until when.
var _way_round: float = 1.0
var _turn_in: float = 5.0
var _ring_in: float = 0.0
var _sound: AudioStreamPlayer3D


static func make(p_voice: StringName, p_choir: TheNine) -> Singer:
	var s := Singer.new()
	s.voice = p_voice
	s.choir = p_choir
	s.display_name = NAMES[p_voice]
	s.body_height = SIZES[p_voice].x
	s.body_radius = SIZES[p_voice].y
	s.body_color = COLORS[p_voice]
	s.max_health = p_choir.f("singer_health") * Game.enemy_health_scale() * Game.affix_scale(&"boss_health")
	return s


func _ready() -> void:
	super._ready()
	# They pass through each other and never shove you around.
	collision_mask = LAYER_WORLD
	_sound = AudioStreamPlayer3D.new()
	_sound.stream = load("res://assets/sounds/song_%s.wav" % voice)
	_sound.unit_size = 14.0
	_sound.position.y = 1.8
	_sound.bus = &"Master"
	add_child(_sound)


func _make_model() -> CharacterModel:
	var art := ArtSlot.model("singer_" + voice, body_color)
	return art if art != null else SingerModel.new().build(body_color, voice)


func _on_damaged(_hit: HitInfo) -> void:
	choir.engage()


func is_singing() -> bool:
	return is_casting()


func sing() -> void:
	var seconds := choir.f(String(SONGS[voice]).to_lower() + "_cast")
	start_cast(SONGS[voice], seconds, true, choir.song_done.bind(self))
	pose_tell(&"sing", {"seconds": seconds})


func interrupt() -> bool:
	var stopped := super.interrupt()
	if stopped and not is_puppet():
		pose_tell(&"hush")
	return stopped


func _process(delta: float) -> void:
	super._process(delta)
	if is_dead:
		return
	_show_song(delta)
	if is_puppet() or not choir.is_engaged or auras.has(&"stunned"):
		return
	var p := attack_target()
	if p == null:
		return
	face_toward(p.global_position)
	_strike_in -= delta
	if _strike_in > 0.0 or is_singing():
		return
	var gap := choir._flat(global_position, p.global_position)
	if voice == &"low":
		if gap <= choir.f("low_reach") + 0.8:
			_strike_in = choir.f("slap_every")
			pose_tell(&"melee_swing")
			p.call(&"take_damage", choir.dmg(choir.f("slap_damage")) * outgoing_damage_multiplier(), &"physical", display_name)
	elif gap <= choir.f("bolt_range"):
		_strike_in = choir.roll("bolt_every")
		Fx.lightning(get_parent(), global_position + Vector3(0, body_height * 0.8, 0), p.call(&"center"), (SingerModel.LIGHTS[voice] as Color), 0.05)
		p.call(&"take_damage", choir.dmg(choir.f("bolt_damage")) * outgoing_damage_multiplier(), &"shadow", display_name)


## Light, rings of sound and the song itself, on every screen.
func _show_song(delta: float) -> void:
	if not is_singing():
		if _sound.playing:
			_sound.stop()
		return
	if not _sound.playing:
		_sound.play()
	_ring_in -= delta
	if _ring_in <= 0.0:
		_ring_in = 0.9
		# Every screen does this by itself.
		Net.quietly(func() -> void:
			if not ArtSlot.effect(get_parent(), "song_" + voice, global_position):
				Fx.ring(get_parent(), global_position + Vector3(0, 0.1, 0), SingerModel.LIGHTS[voice], 4.5, 0.8))
	if voice == &"high":
		var me := get_tree().get_first_node_in_group(&"player") as Player
		model.set(&"scream", me.auras.value(&"shriek") if me != null else 0.0)


func desired_velocity() -> Vector3:
	if is_dead or choir == null or not choir.is_engaged or auras.has(&"stunned"):
		return Vector3.ZERO
	var p := attack_target()
	if p == null:
		return Vector3.ZERO
	var to := (p.global_position - global_position).slide(Vector3.UP)
	match voice:
		&"low":
			return to.normalized() * choir.f("low_speed") if to.length() > choir.f("low_reach") * 0.8 else Vector3.ZERO
		&"middle":
			if is_singing():
				return Vector3.ZERO
			var want := choir.f("middle_distance")
			if to.length() > want + 2.0:
				return to.normalized() * choir.f("middle_speed")
			if to.length() < want - 3.0:
				return _keep_inside(-to.normalized()) * choir.f("middle_speed")
			return Vector3.ZERO
	return _round_the_edge()


func _keep_inside(way: Vector3) -> Vector3:
	var from_middle := (global_position - choir.arena_center).slide(Vector3.UP)
	if from_middle.length() > choir.arena_radius - 3.0 and way.dot(from_middle) > 0.0:
		return way.slide(from_middle.normalized()).normalized()
	return way


func _round_the_edge() -> Vector3:
	_turn_in -= get_physics_process_delta_time()
	if _turn_in <= 0.0:
		_turn_in = randf_range(5.0, 10.0)
		_way_round = -_way_round if randf() < 0.5 else _way_round
	var out := (global_position - choir.arena_center).slide(Vector3.UP)
	var round_it := out.normalized().cross(Vector3.UP) * _way_round
	var pull := out.normalized() * clampf(choir.arena_radius - 3.2 - out.length(), -1.0, 1.0)
	return (round_it + pull).normalized() * choir.f("high_speed")


func _after_death() -> void:
	if is_dead:
		super._after_death()


## After a wipe the whole choir stands again.
func rise_again() -> void:
	is_dead = false
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	collision_layer = LAYER_ENEMY
	scale = Vector3.ONE
	_name_label.visible = true
	_strike_in = randf_range(1.5, 3.5)
	reset_enemy()
	if model != null:
		model.play_tell(&"hush")
	face_toward(choir.arena_center)
