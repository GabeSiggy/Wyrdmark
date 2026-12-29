class_name RemotePlayer
extends Player
## A friend's character on your screen (online co-op spec N9). It looks like their class and
## follows the state their game sends 20 times a second, drawn about 100 ms behind so it moves
## smoothly. It has no camera, no input and no combat node: their own game runs all of that.
## Anything that would change them (damage, heals, knockbacks, stuns, Soaked, auras) is sent to
## their machine, where their shields, defensives and cheat-deaths apply (spec N14, N16).

var crew := -1
var display_name: String = "Friend"
## Their character's saved look (CharacterLook.to_save), sent with the party list.
var look_save: Dictionary = {}
var cast_name: String = ""
var cast_progress: float = 0.0

var _target_pos: Vector3
var _target_yaw: float = 0.0
var _has_state: bool = false
## Until then, trust what this machine set them to carry over their slightly older snapshots.
var _carry_until: float = -1.0
var _label: Label3D
var _party_buff_ids: Array[StringName] = []


func _ready() -> void:
	add_to_group(&"party")
	add_to_group(&"allies")
	add_to_group(&"remote_players")
	tuning = load("res://data/tuning/combat_tuning.tres")
	collision_layer = EnemyBase.LAYER_PLAYER
	collision_mask = 0
	auras = NetAuraSet.new(_forward_aura)
	_build_body()
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 40
	_label.outline_size = 10
	_label.pixel_size = 0.006
	_label.position.y = 2.55
	_label.modulate = Game.base_class_look(class_id)["ui"]
	add_child(_label)
	add_child(preload("res://scripts/ui/overhead_effects.gd").new(_label))
	_target_pos = global_position
	respawn_point = global_position
	max_health = tuning.max_health
	health = max_health


func model_look() -> Dictionary:
	var base := Game.base_class_look(class_id)
	if look_save.is_empty():
		return base
	var look := CharacterLook.from_save(look_save)
	look.clamp_to(Cosmetics.options)
	return look.model_look(class_id, base, Cosmetics.options, Cosmetics.catalog)


func _forward_aura(kind: StringName, args: Array) -> void:
	Net.send_player_call(peer_id, &"aura_" + kind, args)


## Takes a state dictionary from NetCodec.decode_player.
func apply_state(s: Dictionary) -> void:
	crew = int(s.get("crew", -1))
	_target_pos = s["pos"]
	_target_yaw = s["yaw"]
	if not _has_state:
		_has_state = true
		global_position = _target_pos
		rotation.y = _target_yaw
	max_health = maxf(float(s["max_health"]), 1.0)
	health = float(s["health"])
	is_moving = s["moving"]
	cast_name = s["cast_name"]
	cast_progress = s["cast_progress"]
	if Game.time >= _carry_until:
		carrying = s["carrying"]
	(auras as NetAuraSet).load_snapshot(s["auras"])
	_party_buff_ids.clear()
	for id: Variant in s["party_buffs"]:
		_party_buff_ids.append(StringName(id))
	var dead: bool = s["dead"]
	if dead and not is_dead:
		is_dead = true
		died.emit()
	elif not dead and is_dead:
		is_dead = false
		respawned.emit()


func _unhandled_input(_event: InputEvent) -> void:
	pass


func _physics_process(delta: float) -> void:
	# Smooth toward the latest state; snap if they teleported (respawn, skip).
	# The velocity is only for the model's walk animation.
	velocity = (_target_pos - global_position) * 12.0
	if global_position.distance_to(_target_pos) > 8.0:
		global_position = _target_pos
	else:
		global_position = global_position.lerp(_target_pos, minf(1.0, 12.0 * delta))
	rotation.y = lerp_angle(rotation.y, _target_yaw, minf(1.0, 12.0 * delta))


func _process(delta: float) -> void:
	auras.tick(delta)
	var text := display_name
	if is_dead:
		text += " (dead)"
	elif cast_name != "":
		text += "\n" + cast_name
	_label.text = text
	# Síofra stole it (Wispmire spec, Name Thief).
	_label.visible = not auras.has(&"name_stolen")
	_carry_orb.visible = carrying != &""
	if carrying == &"hunt_rune":
		_carry_mat.albedo_color = Color(0.4, 1.0, 0.5)
	elif carrying == &"name_rune":
		_carry_mat.albedo_color = Color(1.0, 0.85, 0.3)
	_body_mat.albedo_color = _base_color.lerp(Color(0.2, 0.5, 1.0), 0.5 if is_soaked() else 0.0)


func in_combat() -> bool:
	return Game.time - last_damage_time < tuning.out_of_combat_seconds


# ------------------------------------------------- calls forwarded to the friend's machine

func take_damage(amount: float, school: StringName, source_name: String, show_text: bool = true) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	last_damage_time = Game.time
	Net.send_player_call(peer_id, &"take_damage", [amount, school, source_name, show_text])
	return amount


func receive_heal(amount: float, show_text: bool = true) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	Net.send_player_call(peer_id, &"receive_heal", [amount, show_text])
	# Best guess at the healing done; their machine has the exact number.
	return minf(amount, max_health - health)


func apply_soaked(seconds: float) -> void:
	(auras as NetAuraSet).apply_local(&"soaked", seconds)
	Net.send_player_call(peer_id, &"apply_soaked", [seconds])


func knockback(from: Vector3, strength: float) -> void:
	Net.send_player_call(peer_id, &"knockback", [from, strength])


func pull_toward(point: Vector3, seconds: float) -> void:
	Net.send_player_call(peer_id, &"pull_toward", [point, seconds])


func haul(point: Vector3) -> void:
	Net.send_player_call(peer_id, &"haul", [point])


func sweep(dir: Vector3, distance: float, seconds: float) -> void:
	Net.send_player_call(peer_id, &"sweep", [dir, distance, seconds])


func lose_health(amount: float, source_name: String) -> void:
	Net.send_player_call(peer_id, &"lose_health", [amount, source_name])


func stun(seconds: float, label: String = "Stunned") -> void:
	Net.send_player_call(peer_id, &"stun", [seconds, label])


func root(seconds: float) -> void:
	Net.send_player_call(peer_id, &"root", [seconds])


func trash_cc(kind: StringName, seconds: float, label: String) -> bool:
	if is_dead or auras.has(&"cc_immune"):
		return false
	Net.send_player_call(peer_id, &"trash_cc", [kind, seconds, label])
	return true


func add_threat_stack(threat: StringName) -> void:
	Net.send_player_call(peer_id, &"add_threat_stack", [threat])


func add_death_throes(damage_per_second: float, seconds: float) -> void:
	Net.send_player_call(peer_id, &"add_death_throes", [damage_per_second, seconds])


func carry(what: StringName) -> void:
	carrying = what
	_carry_until = Game.time + 0.6
	Net.send_player_call(peer_id, &"carry", [what])


func gain_rune(pick: int) -> void:
	Net.send_player_call(peer_id, &"gain_rune", [pick])


func tell(text: String, color: Color) -> void:
	Net.send_player_call(peer_id, &"tell", [text, color])


func revive(fraction: float) -> void:
	Net.send_player_call(peer_id, &"revive", [fraction])


func drift_toward(point: Vector3, speed: float, stop_distance: float, seconds: float) -> void:
	Net.send_player_call(peer_id, &"drift_toward", [point, speed, stop_distance, seconds])


func stop_drift() -> void:
	Net.send_player_call(peer_id, &"stop_drift", [])


func cancel_pull() -> void:
	Net.send_player_call(peer_id, &"cancel_pull", [])


# ------------------------------------------------- group roles (threat, party buffs)

func threat_multiplier() -> float:
	if class_id in [&"barrow_knight", &"wreck_captain"]:
		return (load("res://data/tuning/barrow_knight_tuning.tres") as BarrowKnightTuning).threat_multiplier
	return 1.0


## The buff and curse passives their own game says they have slotted.
func party_buff_ids() -> Array[StringName]:
	return _party_buff_ids


func die(_source_name: String) -> void:
	pass


func respawn() -> void:
	pass
