extends RemotePlayer
## A pretend friend for tests on one machine: a RemotePlayer whose "own machine" is itself, so
## damage, stuns and runes land here instead of being sent over the network. God mode doesn't cover it.

var hits: Array[String] = []
var stuns: int = 0
var pulls: int = 0
var heals: float = 0.0


func _ready() -> void:
	super._ready()
	auras = AuraSet.new()
	_target_pos = global_position


func go_to(at: Vector3) -> void:
	global_position = at
	_target_pos = at


func took(source: String) -> int:
	return hits.count(source)


func take_damage(amount: float, _school: StringName, source_name: String, _show_text: bool = true) -> float:
	if is_dead:
		return 0.0
	hits.append(source_name)
	health -= amount
	if health <= 0.0:
		health = 0.0
		is_dead = true
		carrying = &""
	return amount


func receive_heal(amount: float, _show_text: bool = true) -> float:
	heals += amount
	health = minf(max_health, health + amount)
	return amount


func apply_soaked(seconds: float) -> void:
	auras.apply(&"soaked", seconds)


func pull_toward(point: Vector3, _seconds: float) -> void:
	pulls += 1
	go_to(point)


func stun(_seconds: float, _label: String = "Stunned") -> void:
	stuns += 1


func carry(what: StringName) -> void:
	carrying = what


func revive(fraction: float) -> void:
	is_dead = false
	health = max_health * fraction


func gain_rune(_pick: int) -> void:
	hits.append("rune")


func knockback(_from: Vector3, _strength: float) -> void:
	pass


func drift_toward(_point: Vector3, _speed: float, _stop_distance: float, _seconds: float) -> void:
	pass


func tell(_text: String, _color: Color) -> void:
	pass
